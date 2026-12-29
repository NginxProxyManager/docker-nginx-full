#############
# Nginx Builder
#############

FROM debian:trixie-slim AS nginxbuilder

ARG OPENRESTY_VERSION
ARG LUA_VERSION
ARG LUAROCKS_VERSION

ENV OPENRESTY_VERSION=${OPENRESTY_VERSION} \
	LUA_VERSION=${LUA_VERSION} \
	LUAROCKS_VERSION=${LUAROCKS_VERSION} \
	SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt

RUN apt-get update \
	&& apt-get install -y \
	build-essential \
	ca-certificates \
	libncurses-dev \
	libpcre2-dev \
	libreadline-dev \
	libssl-dev \
	openssl unzip \
	wget \
	zlib1g-dev \
	git \
	libmaxminddb-dev \
	dos2unix

# Lua build and install
COPY ./docker/scripts/build-lua.sh /tmp/build-lua.sh
RUN /tmp/build-lua.sh
COPY ./docker/scripts/install-lua.sh /tmp/install-lua.sh
RUN /tmp/install-lua.sh

# Nginx build and install
COPY ./docker/scripts/build-openresty.sh /tmp/build-openresty.sh
RUN /tmp/build-openresty.sh
COPY ./docker/scripts/install-openresty.sh /tmp/install-openresty.sh
RUN /tmp/install-openresty.sh

# Strip binaries and remove static libs and docs before copying to final image.
# Lua and LuaJIT headers stay so that `luarocks install` can build C rocks downstream.
# The scripts removed from /etc/nginx/bin need Perl modules that perl-base doesn't have.
RUN strip --strip-unneeded /usr/sbin/nginx /usr/local/bin/lua /usr/local/bin/luac \
	&& find /etc/nginx/luajit/bin -type f -name 'luajit-*' -exec strip --strip-unneeded {} + \
	&& find /etc/nginx/luajit/lib /etc/nginx/lualib /usr/lib/nginx/modules /usr/local/lib/lua \
		-type f \( -name '*.so' -o -name '*.so.*' \) -exec strip --strip-unneeded {} + \
	&& rm -rf \
		/etc/nginx/bin/md2pod.pl \
		/etc/nginx/bin/nginx-xml2pod \
		/etc/nginx/bin/opm \
		/etc/nginx/bin/restydoc \
		/etc/nginx/bin/restydoc-index \
		/etc/nginx/pod \
		/etc/nginx/resty.index \
		/etc/nginx/luajit/lib/libluajit-5.1.a \
		/etc/nginx/luajit/share/man \
		/usr/local/lib/liblua.a \
		/usr/local/share/man \
	&& find /usr/local/lib/luarocks/rocks-5.1/*/*/doc -type f ! -name 'LICENSE*' -delete

#############
# Final Image
#############

FROM debian:trixie-slim AS final
LABEL maintainer="Jamie Curnow <jc@jc21.com>"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG TARGETPLATFORM
RUN echo "Base: debian:trixie-slim, ${TARGETPLATFORM:-linux/amd64}" > /built-for-arch

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
	adduser \
	ca-certificates \
	curl \
	fail2ban \
	figlet \
	jq \
	libmaxminddb0 \
	libpcre2-8-0 \
	libreadline8 \
	nftables \
	openssl \
	tzdata \
	unzip \
	xz-utils \
	zlib1g \
	&& apt-get clean \
	&& rm -rf /var/lib/apt/lists/* \
	&& rm -rf /var/cache/* /var/log/* /tmp/* /var/lib/dpkg/status-old /usr/share/man/* \
	&& mkdir -p /var/log/nginx /var/cache/nginx

COPY ./docker/files/.bashrc /root/.bashrc

# Copy installed OpenResty, Lua, and Luarocks trees from builder
COPY --from=nginxbuilder /etc/nginx /etc/nginx
COPY --from=nginxbuilder /usr/sbin/nginx /usr/sbin/nginx
COPY --from=nginxbuilder /usr/lib/nginx /usr/lib/nginx
COPY --from=nginxbuilder /usr/local /usr/local

ARG OPENRESTY_VERSION
ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
	OPENRESTY_VERSION=${OPENRESTY_VERSION}

LABEL org.label-schema.schema-version="1.0" \
	org.label-schema.license="MIT" \
	org.label-schema.name="nginx-full" \
	org.label-schema.description="A base image for use by Nginx Proxy Manager" \
	org.label-schema.url="https://github.com/nginxproxymanager/docker-nginx-full" \
	org.label-schema.vcs-url="https://github.com/nginxproxymanager/docker-nginx-full.git" \
	org.label-schema.cmd="docker run --rm -ti nginxproxymanager/nginx-full:latest"
