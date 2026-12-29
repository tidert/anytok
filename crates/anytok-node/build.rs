fn main() {
    let target_os = std::env::var("CARGO_CFG_TARGET_OS").unwrap_or_default();
    let target_env = std::env::var("CARGO_CFG_TARGET_ENV").unwrap_or_default();
    if target_os == "windows" && target_env == "gnu" {
        // `napi-sys` resolves all Node-API symbols dynamically at runtime via `libloading` on Windows,
        // so cross-compiling `x86_64-pc-windows-gnu` does not link against `libnode.dll`.
        println!("cargo::rustc-check-cfg=cfg(napi_wasi_threads)");
        println!("cargo::rustc-check-cfg=cfg(napi_wasi_no_heap_sync)");
        return;
    }
    napi_build::setup();
}
