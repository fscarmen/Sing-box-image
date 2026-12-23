# 构建阶段
FROM alpine:latest AS builder

# 接收从 GitHub Actions 传来的参数
ARG VERSION
ARG TARGETOS
ARG TARGETARCH
ARG SUFFIX

RUN set -eux; \
    apk add --no-cache wget tar; \
    \
    FILENAME="sing-box-${VERSION}-linux-${TARGETARCH}${SUFFIX}"; \
    DOWNLOAD_URL="https://github.com/SagerNet/sing-box/releases/download/v${VERSION}/${FILENAME}.tar.gz"; \
    \
    echo "========================================"; \
    echo "VERSION     : ${VERSION}"; \
    echo "TARGETARCH  : ${TARGETARCH}"; \
    echo "SUFFIX      : ${SUFFIX}"; \
    echo "FILENAME    : ${FILENAME}"; \
    echo "DOWNLOAD_URL: ${DOWNLOAD_URL}"; \
    echo "========================================"; \
    \
    # 重试下载（最多 5 次）
    for i in 1 2 3 4 5; do \
        echo ">>> Attempt $i: downloading..."; \
        if wget --timeout=30 --tries=2 -O "/tmp/${FILENAME}.tar.gz" "${DOWNLOAD_URL}"; then \
            echo ">>> Download success on attempt $i"; \
            break; \
        else \
            echo ">>> Download failed on attempt $i"; \
            if [ $i -eq 5 ]; then \
                echo "ERROR: Failed to download after 5 attempts"; \
                exit 1; \
            fi; \
            echo ">>> Waiting 15 seconds before retry..."; \
            sleep 15; \
        fi; \
    done; \
    \
    # 解压并移动
    tar xzf "/tmp/${FILENAME}.tar.gz" -C /tmp; \
    mv "/tmp/${FILENAME}/sing-box" /tmp/sing-box; \
    \
    # 简单验证
    /tmp/sing-box version || true; \
    ls -lh /tmp/sing-box

# 运行阶段
FROM scratch

COPY --from=builder /tmp/sing-box /usr/local/bin/sing-box

ENTRYPOINT ["sing-box"]
