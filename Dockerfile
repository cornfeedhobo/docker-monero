# Multistage docker build, requires docker 17.05

# builder stage
FROM alpine:3.10 as builder

RUN set -ex && apk add --update --no-cache \
		autoconf \
		automake \
		boost \
		boost-atomic \
		boost-build \
		boost-build-doc \
		boost-chrono \
		boost-container \
		boost-context \
		boost-contract \
		boost-coroutine \
		boost-date_time \
		boost-dev \
		boost-doc \
		boost-fiber \
		boost-filesystem \
		boost-graph \
		boost-iostreams \
		boost-libs \
		boost-locale \
		boost-log \
		boost-log_setup \
		boost-math \
		boost-prg_exec_monitor \
		boost-program_options \
		boost-python2 \
		boost-python3 \
		boost-random \
		boost-regex \
		boost-serialization \
		boost-stacktrace_basic \
		boost-stacktrace_noop \
		boost-static \
		boost-system \
		boost-thread \
		boost-timer \
		boost-type_erasure \
		boost-unit_test_framework \
		boost-wave \
		boost-wserialization \
		ca-certificates \
		cmake \
		curl \
		dev86 \
		doxygen \
		eudev-dev \
		file \
		g++ \
		git \
		graphviz \
		libexecinfo-dev \
		libsodium-dev \
		libtool \
		libusb-dev \
		linux-headers \
		make \
		miniupnpc-dev \
		ncurses-dev \
		openssl-dev \
		pcsc-lite-dev \
		pkgconf \
		protobuf-dev \
		rapidjson-dev \
		readline-dev \
		unbound-dev \
		zeromq-dev

# zmq.hpp
ARG CPPZMQ_VERSION=v4.4.1
ARG CPPZMQ_HASH=f5b36e563598d48fcc0d82e589d3596afef945ae
RUN set -ex \
	&& git clone --depth 1 -b ${CPPZMQ_VERSION} https://github.com/zeromq/cppzmq.git \
	&& cd cppzmq \
	&& test `git rev-parse HEAD` = ${CPPZMQ_HASH} || exit 1 \
	&& mkdir /usr/local/include \
	&& mv *.hpp /usr/local/include/

WORKDIR /usr/local

ARG TARGETARCH
ARG NPROC
ENV CFLAGS='-fPIC'
ENV CXXFLAGS='-fPIC -DELPP_FEATURE_CRASH_LOG'

# Monero
ARG MONERO_VERSION
ENV MONERO_HASH=1a9a984d2631b7f01637d8119c55f8effd24f72c
RUN set -ex \
	&& git clone --recursive --depth 1 -b "${MONERO_VERSION}" https://github.com/monero-project/monero.git \
	&& cd monero \
	&& test `git rev-parse HEAD` = ${MONERO_HASH} || exit 1 \
	&& case "$TARGETARCH" in \
		amd64) target=release-static ;; \
		arm64) target=release-static-linux-armv8 ;; \
		*) exit 1 ;; \
	esac \
	&& nice -n 19 ionice -c2 -n7 make -j"${NPROC:-$(nproc)}" USE_SINGLE_BUILDDIR=1 "$target"

# runtime stage
FROM alpine:3.10

RUN set -ex && apk add --update --no-cache \
		ca-certificates \
		libexecinfo \
		libsodium \
		ncurses-libs \
		pcsc-lite-libs

COPY --from=builder /usr/local/monero/build/release/bin/* /usr/local/bin/

# Contains the blockchain and wallet files
VOLUME /root/.bitmonero
WORKDIR /root/.bitmonero

ADD entrypoint.sh /entrypoint.sh
ENTRYPOINT [ "/entrypoint.sh" ]

CMD [ "monerod", \
		"--p2p-bind-ip=0.0.0.0", \
		"--p2p-bind-port=18080", \
		"--rpc-bind-ip=0.0.0.0", \
		"--rpc-bind-port=18081", \
		"--non-interactive", \
		"--confirm-external-bind" ]

EXPOSE 18080 18081
