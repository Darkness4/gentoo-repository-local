EAPI=8

inherit cargo desktop xdg

DESCRIPTION="A Jellyfin Desktop Client"
HOMEPAGE="https://github.com/andrewrabert/${PN}"

if [[ ${PV} == *9999* ]]; then
	EGIT_REPO_URI="https://github.com/andrewrabert/${PN}.git"
	# third_party/mpv is only built on macOS/Windows; Linux uses system libmpv
	EGIT_SUBMODULES=()
	inherit git-r3
else
	SRC_URI="https://github.com/andrewrabert/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="~amd64"
	S="${WORKDIR}/${PN}-${PV}"
fi

# GPL-2 for the app, BSD for the bundled prebuilt CEF
LICENSE="GPL-2 BSD"
SLOT="0"
IUSE="+kde"

RDEPEND="
	dev-libs/openssl:=
	dev-libs/wayland
	media-video/mpv:=[libmpv]
	x11-libs/libX11
	x11-libs/libxcb:=
	x11-libs/libxkbcommon[X]
"
DEPEND="${RDEPEND}"
BDEPEND="
	llvm-core/clang
	virtual/pkgconfig
"

# CEF is downloaded as prebuilt binaries by `cargo xtask fetch-cef`
QA_PREBUILT="opt/${PN}/*.so* opt/${PN}/*.bin"

src_unpack() {
	if [[ ${PV} == *9999* ]]; then
		git-r3_src_unpack
		# cargo fetch runs in the cwd; the workspace manifest is src/Cargo.toml
		pushd "${S}/src" >/dev/null || die
		cargo_live_src_unpack
		popd >/dev/null || die
	else
		cargo_src_unpack
	fi

	cd "${S}" || die
	cargo xtask fetch-cef || die
}

src_compile() {
	local args=( --out build )
	use kde || args+=( --no-kde-palette )
	cargo xtask build "${args[@]}" || die
}

src_install() {
	local dir="/opt/${PN}"

	# Main binary + CEF shared libs (rpath is $ORIGIN, so keep them together)
	exeinto "${dir}"
	doexe build/${PN} build/*.so*

	# CEF data/resource files
	insinto "${dir}"
	doins build/*.pak build/*.dat build/*.bin
	doins -r build/locales
	[[ -d build/mpv ]] && doins -r build/mpv

	dosym -r "${dir}/${PN}" /usr/bin/${PN}

	doicon -s scalable resources/linux/net.nullsum.JelliumDesktop.svg
	domenu resources/linux/net.nullsum.JelliumDesktop.desktop
	insinto /usr/share/metainfo
	doins resources/linux/net.nullsum.JelliumDesktop.metainfo.xml
}
