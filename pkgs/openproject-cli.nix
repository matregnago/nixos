
{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "openproject-cli";
  version = "0.5.5";

  src = fetchFromGitHub {
    owner = "opf";
    repo = "openproject-cli";
    rev = "v${version}";
    hash = "sha256-Sr+uoMOnErUWyer/wQ+M+X3uyh/iPJFvgPBK2dQaLIA=";
  };

  vendorHash = "sha256-1e7tfli3kS5hOeTmMTU3pNEb8KWP7vzyG4TSLjewh6k=";

  subPackages = [ "." ];

  postInstall = ''
    mv $out/bin/openproject-cli $out/bin/op
  '';

  meta = {
    description = "Command-line interface for OpenProject";
    homepage = "https://github.com/opf/openproject-cli";
    license = lib.licenses.gpl3Only;
    mainProgram = "op";
  };
}
