{
  lib,
  buildGoModuleFor,
  sources,
}:
let
  # nvfetcher pins the release tag verbatim (`vX.Y.Z`) because `fetch.github`
  # fetches rev `$ver` and pint's tags carry the `v`. Strip it for the
  # user-facing version and the `main.version` ldflag.
  version = lib.removePrefix "v" sources.pint.version;

  # pint v0.88.0's go.mod requires go >= 1.27.0; nixpkgs' default `go` (via
  # buildGoModule) was 1.26.x on 26.05 (26.11 ships 1.27.x) and GOTOOLCHAIN=local blocks
  # auto-fetching a newer toolchain during the sandboxed build. Declare the
  # go.mod minimum here and let buildGoModuleFor (tc-32sf5,
  # lib/versioned-go-module.nix) resolve the matching buildGoNNNModule,
  # instead of hand-picking `buildGo127Module` as a package argument -- bump
  # this string, not the builder name, next time pint's go.mod moves.
  goVersion = "1.27";
in
(buildGoModuleFor goVersion) {
  pname = "pint";
  inherit version;
  src = sources.pint.src;

  # pint has no in-tree `vendor/` dir; deps are fetched and vendored by nix.
  # Re-hashed for buildGo127Module (2026-09-12): the go1.27 module resolver
  # produced a different vendor tree than go1.26 did for the same go.sum.
  # Re-hashed again for v0.89.2 (2026-10-14, pg2-c3p5s): the nvfetcher bump to
  # v0.89.2 refreshes the source pin only, not this vendorHash, so go.sum moved
  # and the old hash became a fixed-output mismatch.
  vendorHash = "sha256-gRx8DrbqNaO/KlNY2nq8Bmu6L2c42iOia7dy595Awe4=";

  subPackages = [ "cmd/pint" ];

  # pint is urfave/cli/v3: its version ldflag symbol is the lowercase package
  # main `version` var (see cmd/pint/main.go), not the mkGoBinary convention.
  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
  ];

  # Skip upstream Go tests: they are slow and not needed to validate the
  # repackage; the nvfetcher-pinned SHA is the integrity proof.
  doCheck = false;

  meta = {
    description = "Prometheus rule linter/validator";
    homepage = "https://github.com/cloudflare/pint";
    license = lib.licenses.asl20;
    mainProgram = "pint";
    platforms = lib.platforms.unix;
  };
}
