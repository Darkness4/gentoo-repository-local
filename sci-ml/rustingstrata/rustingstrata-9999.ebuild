# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Edition 2024 and let-chains need 1.88.
RUST_MIN_VER="1.88.0"

inherit cargo git-r3 optfeature

DESCRIPTION="Pure-Rust GGUF inference engine for MoE models that do not fit in VRAM"
HOMEPAGE="https://github.com/RustingStudio/RustingStrata"
EGIT_REPO_URI="https://github.com/RustingStudio/RustingStrata.git"

LICENSE="RustingStrata-1.0"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD CDLA-Permissive-2.0 ISC MIT Unicode-3.0 ZLIB"
SLOT="0"

# The integration tests want GGUF model files and a GPU.
RESTRICT="test"

# tokenizers' onig feature: link the system oniguruma instead of the bundled copy.
DEPEND="dev-libs/oniguruma:="
RDEPEND="${DEPEND}"

QA_FLAGS_IGNORED="usr/bin/rustingstrata"

src_unpack() {
	git-r3_src_unpack
	# src_unpack runs in ${WORKDIR}; cargo fetch needs the Cargo.toml in ${S}.
	pushd "${S}" >/dev/null || die
	cargo_live_src_unpack
	popd >/dev/null || die
}

src_prepare() {
	default
	# Upstream forces -C target-cpu=native; leave codegen to the user's RUSTFLAGS.
	rm -f .cargo/config.toml || die
}

src_configure() {
	export RUSTONIG_SYSTEM_LIBONIG=1
	cargo_src_configure
}

src_install() {
	cargo_src_install
	dodoc README.md ROADMAP.md
	dodoc -r docs/.
}

pkg_postinst() {
	elog "GPU backends are loaded at run time; install the one for your card:"
	optfeature "Vulkan backend" media-libs/vulkan-loader
	optfeature "CUDA backend (NVRTC)" dev-util/nvidia-cuda-toolkit
	optfeature "HIP backend (ROCm)" dev-util/hip
	elog
	elog "Upstream builds with -C target-cpu=native for the CPU expert path."
	elog "To get the same, add it to RUSTFLAGS for this package, e.g. in"
	elog "/etc/portage/env: RUSTFLAGS=\"\${RUSTFLAGS} -C target-cpu=native\""
	elog
	elog "'rustingstrata update' is disabled for a /usr/bin install; update with emerge."
}
