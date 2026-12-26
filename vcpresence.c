// VCPRESENCE for Windows x64. The script thread only copies a small event.
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <vise.h>

#define VIEW(s) ((vise_str_view_t){s, sizeof(s)-1})
#ifdef VCP_TEST
#define PIPE_PREFIX "\\\\.\\pipe\\vcpresence-test-"
#else
#define PIPE_PREFIX "\\\\.\\pipe\\discord-ipc-"
#endif

typedef struct { char details[32], state[129]; ULONGLONG seen; } Status;
static SRWLOCK lock = SRWLOCK_INIT;
static Status latest;
static HANDLE stop, worker;
static vise_handle_t token;

static void VISE_CALL capture(void *user, vise_str_view_t name, vise_str_view_t json) {
    (void)user; (void)name;
    const char *p = json.data;
    if (!p || json.len < 6 || json.len > 137 || p[0] != '"' || p[json.len-1] != '"') return;
    const char *sep = memchr(p+1, '|', json.len-2);
    if (!sep) return;
    Status next = {0};
    size_t who = sep-p-1, n = json.len-who-3;
    if (who == 5 && !memcmp(p+1, "Jason", 5)) strcpy(next.details, "Playing as Jason");
    else if (who == 5 && !memcmp(p+1, "Lucia", 5)) strcpy(next.details, "Playing as Lucia");
    else if (who == 1 && p[1] == '-') strcpy(next.details, "Story Mode");
    else return;
    if (n < 2 || n > 128) return;
    for (size_t i=0; i<n; ++i) {
        unsigned char c = sep[i+1];
        if (c < 32 || c > 126 || c == '"' || c == '\\' || c == '|' || c == '$') return;
        next.state[i] = c;
    }
    char lower[129] = {0};
    for (size_t i=0; i<n; ++i) {
        char c = next.state[i];
        lower[i] = c >= 'A' && c <= 'Z' ? c + ('a'-'A') : c;
    }
    if (strstr(lower,"wallet") || strstr(lower,"bank") || strstr(lower,"stash") ||
        strstr(lower,"money") || strstr(lower,"http") || strstr(lower,"@")) return;
    next.seen = GetTickCount64();
    AcquireSRWLockExclusive(&lock);
    latest = next;
    ReleaseSRWLockExclusive(&lock);
}

// Cancel pending I/O before freeing its buffers or unloading this module.
static BOOL transfer(HANDLE pipe, BOOL writing, void *data, DWORD size) {
    OVERLAPPED ov = {0};
    ov.hEvent = CreateEventW(NULL, TRUE, FALSE, NULL);
    if (!ov.hEvent) return FALSE;
    BOOL ok = FALSE;
    DWORD done = 0;
    while (size && WaitForSingleObject(stop, 0) == WAIT_TIMEOUT) {
        ResetEvent(ov.hEvent);
        BOOL ready = writing ? WriteFile(pipe, data, size, NULL, &ov)
                             : ReadFile(pipe, data, size, NULL, &ov);
        if (!ready && GetLastError() != ERROR_IO_PENDING) break;
        HANDLE waits[] = {stop, ov.hEvent};
        if (!ready && WaitForMultipleObjects(2, waits, FALSE, 2000) != WAIT_OBJECT_0+1) {
            CancelIoEx(pipe, &ov);
            GetOverlappedResult(pipe, &ov, &done, TRUE);
            break;
        }
        if (!GetOverlappedResult(pipe, &ov, &done, FALSE) || !done) break;
        data = (char *)data + done;
        size -= done;
    }
    ok = size == 0;
    CloseHandle(ov.hEvent);
    return ok;
}

static BOOL frame(HANDLE pipe, DWORD op, char *data, DWORD len) {
    DWORD header[2] = {op, len};
    return transfer(pipe, TRUE, header, sizeof header) && transfer(pipe, TRUE, data, len);
}

static BOOL exchange(HANDLE pipe, DWORD op, char *msg, const char *expect) {
    if (!frame(pipe, op, msg, (DWORD)strlen(msg))) return FALSE;
    for (int i=0; i<6; ++i) {
        DWORD h[2];
        char reply[32769];
        if (!transfer(pipe, FALSE, h, sizeof h) || h[1] >= sizeof reply ||
            !transfer(pipe, FALSE, reply, h[1])) return FALSE;
        reply[h[1]] = 0;
        if (h[0] == 3) {
            if (!frame(pipe, 4, reply, h[1])) return FALSE;
        } else if (h[0] != 1 || strstr(reply, "\"ERROR\"")) return FALSE;
        else if (strstr(reply, expect)) return TRUE;
    }
    return FALSE;
}

static HANDLE connect_client(void) {
    for (int i=0; i<10; ++i) {
        char path[80];
        snprintf(path, sizeof path, PIPE_PREFIX "%d", i);
        HANDLE h = CreateFileA(path, GENERIC_READ|GENERIC_WRITE, 0, NULL, OPEN_EXISTING,
                               FILE_FLAG_OVERLAPPED|SECURITY_SQOS_PRESENT|SECURITY_IDENTIFICATION, NULL);
        if (h == INVALID_HANDLE_VALUE) continue;
        if (exchange(h, 0, "{\"v\":1,\"client_id\":\"1584830952230625523\"}", "\"READY\"")) return h;
        CloseHandle(h);
    }
    return NULL;
}

static DWORD WINAPI publisher(void *unused) {
    (void)unused;
    HANDLE pipe = NULL;
    Status sent = {0};
    ULONGLONG due = 0, heartbeat = 0;
    long long start = (long long)time(NULL);
    unsigned serial = 0;
    while (WaitForSingleObject(stop, 200) == WAIT_TIMEOUT) {
        ULONGLONG now = GetTickCount64();
        if (now < due) continue;
        AcquireSRWLockShared(&lock);
        Status s = latest;
        ReleaseSRWLockShared(&lock);
        BOOL stale = !s.seen || now-s.seen >= 15000;
        if (stale && !pipe) continue;
        if (!stale && pipe && now < heartbeat && !strcmp(s.details, sent.details)
            && !strcmp(s.state, sent.state)) continue;
        due = now + 5000;
        if (!pipe) pipe = connect_client();
        if (!pipe) continue;
        char activity[512] = "null", msg[768], nonce[48];
        if (!stale) snprintf(activity, sizeof activity,
            "{\"details\":\"%s\",\"state\":\"%s\",\"timestamps\":{\"start\":%lld},"
            "\"assets\":{\"large_image\":\"logo_gta6_discord_1024\"}}", s.details, s.state, start);
        snprintf(nonce, sizeof nonce, "\"vcp-%u\"", ++serial);
        snprintf(msg, sizeof msg, "{\"cmd\":\"SET_ACTIVITY\",\"nonce\":%s,"
                 "\"args\":{\"pid\":%lu,\"activity\":%s}}", nonce, GetCurrentProcessId(), activity);
        due = GetTickCount64() + 5000;
        if (!exchange(pipe, 1, msg, nonce) || stale) {
            CloseHandle(pipe);
            pipe = NULL;
        } else {
            sent = s;
            heartbeat = now + 20000;
        }
    }
    if (pipe) CloseHandle(pipe);
    return 0;
}

VISE_PLUGIN_ENTRY(const vise_host_api_v1 *host, vise_plugin_info_v1 *info) {
    if (!vise_host_compatible(host) || !info || (info->size && info->size < sizeof(*info)) ||
        !host->subscribe_event || !host->unsubscribe_event) return VISE_ERR_ABI_MISMATCH;
    if (worker) return VISE_ERR_ALREADY_REGISTERED;
    *info = (vise_plugin_info_v1){sizeof(*info), 1, 10, VIEW("VCPRESENCE"), VIEW("0.2.0"), VIEW("qbaman")};
    latest = (Status){0};
    stop = CreateEventW(NULL, TRUE, FALSE, NULL);
    if (!stop) return VISE_ERR_INTERNAL;
    vise_status_t result = host->subscribe_event(host->ctx, VIEW("vcpresence.state"), capture, NULL, &token);
    if (result == VISE_OK) {
        worker = CreateThread(NULL, 0, publisher, NULL, 0, NULL);
        if (worker) return VISE_OK;
        host->unsubscribe_event(host->ctx, token);
        result = VISE_ERR_INTERNAL;
    }
    CloseHandle(stop);
    stop = NULL;
    return result;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *host) {
    if (!worker) return;
    (void)host; // Loader removes event subscriptions before shutdown.
    SetEvent(stop);
    WaitForSingleObject(worker, INFINITE);
    CloseHandle(worker);
    CloseHandle(stop);
    worker = stop = NULL;
}
