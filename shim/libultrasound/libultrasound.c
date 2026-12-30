#define LOG_TAG "ultrasound"

#include <cutils/properties.h>
#include <errno.h>
#include <log/log.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#define AUDIO_HW_SOCKET "/dev/socket/audio_hw_socket"
#define AUDIO_HW_CMD_SET_PARAM 0x12
#define AUDIO_HW_MAX_PAYLOAD 256
#define AUDIO_HW_TIMEOUT_MS 10000
#define AUDIO_HW_MAX_RETRIES 3

struct audio_hw_msg {
    uint32_t cmd;
    uint32_t len;
    char payload[AUDIO_HW_MAX_PAYLOAD];
};

static int g_sockfd = -1;

static int client_connect(void) {
    if (g_sockfd >= 0) {
        return g_sockfd;
    }

    int fd = socket(AF_UNIX, SOCK_SEQPACKET, 0);
    if (fd < 0) {
        ALOGE("%s: Error in socket() %s", __func__, strerror(errno));
        return -1;
    }

    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    strlcpy(addr.sun_path, AUDIO_HW_SOCKET, sizeof(addr.sun_path));

    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        ALOGE("%s: Error connect server socket %s %s", __func__,
              AUDIO_HW_SOCKET, strerror(errno));
        close(fd);
        return -1;
    }

    g_sockfd = fd;
    return g_sockfd;
}

static void client_disconnect(void) {
    if (g_sockfd >= 0) {
        close(g_sockfd);
        g_sockfd = -1;
    }
}

static int send_audio_param(const char *param) {
    struct audio_hw_msg msg;
    memset(&msg, 0, sizeof(msg));
    msg.cmd = AUDIO_HW_CMD_SET_PARAM;
    size_t len = strlen(param);
    if (len >= AUDIO_HW_MAX_PAYLOAD) {
        len = AUDIO_HW_MAX_PAYLOAD - 1;
    }
    msg.len = (uint32_t)len;
    memcpy(msg.payload, param, len);

    for (int retry = 1; retry <= AUDIO_HW_MAX_RETRIES; retry++) {
        int fd = client_connect();
        if (fd < 0) {
            ALOGE("%s: sockfd not connect %d", __func__, fd);
            ALOGE("%s: retry time %d", __func__, retry);
            continue;
        }

        ssize_t n = write(fd, &msg, sizeof(msg));
        if (n < 0) {
            ALOGE("%s: Error write to server %s", __func__, strerror(errno));
            client_disconnect();
            ALOGE("%s: retry time %d", __func__, retry);
            continue;
        }
        ALOGD("%s: write to server %zd (%s)", __func__, n, msg.payload);

        struct pollfd pfd = { .fd = fd, .events = POLLIN, .revents = 0 };
        int ret = poll(&pfd, 1, AUDIO_HW_TIMEOUT_MS);
        if (ret != 1 || !(pfd.revents & POLLIN)) {
            ALOGE("%s read timeout error", __func__);
            ALOGE("%s: retry time %d", __func__, retry);
            continue;
        }

        uint16_t status = 0;
        n = read(fd, &status, sizeof(status));
        if (n < 0) {
            ALOGE("%s read IO error %s", __func__, strerror(errno));
            client_disconnect();
            ALOGE("%s: retry time %d", __func__, retry);
            continue;
        }

        if ((status & 0xff) != 1) {
            ALOGE("%s read status error %u", __func__, (unsigned)status);
            ALOGE("%s: retry time %d", __func__, retry);
            continue;
        }

        return 0;
    }

    return -1;
}

int ultrasound_is_supported(void) {
    char hwversion[PROPERTY_VALUE_MAX] = {0};
    property_get("ro.boot.hwversion", hwversion, "0.0.0");
    ALOGI("%s: hwversion = %s", __func__, hwversion);
    return 1;
}

int ultrasound_enable(int mode, int enable) {
    ALOGI("%s: enable ultrasound %d mode %d", __func__, enable, mode);
    if (!property_get_bool("vendor.audiohal.miultrasound.enable", false)) {
        ALOGI("%s: miultrasound disabled by property", __func__);
        return 0;
    }
    return send_audio_param(enable ? "ultrasound-proximity=1"
                                   : "ultrasound-proximity=0");
}
