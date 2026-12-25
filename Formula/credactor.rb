class Credactor < Formula
  include Language::Python::Virtualenv

  desc "Scan and redact hardcoded credentials in source trees"
  homepage "https://github.com/rxb06/credactor"
  url "https://files.pythonhosted.org/packages/00/71/7cc17fbdd3a1d2a9c79d04fc313a681f2864f47e6533e68a9263f97c817d/credactor-2.8.0.tar.gz"
  sha256 "786164f69244cb775f5157f22a66867e2faab57ba71950e08af1da4c25eae823"
  license "Apache-2.0"

  # Explicit rather than guessed, so the daily autobump workflow keeps
  # resolving new releases if the PyPI URL layout ever changes.
  livecheck do
    url :stable
    strategy :pypi
  end

  # 3.13 is the newest interpreter in Credactor's CI matrix. Move this forward
  # only once the matrix covers the newer version.
  depends_on "python@3.13"

  # Credactor has no required runtime dependencies. This is its optional
  # [encoding] extra: without it, non-UTF-8 files are read as Latin-1 and their
  # secrets can be missed (Credactor warns, but the finding is still lost).
  resource "charset-normalizer" do
    url "https://files.pythonhosted.org/packages/c2/c3/cae6d3bdefd96a941ffc247c714ac4babc488a69012e11c058f6c17c6c47/charset_normalizer-3.5.3.tar.gz"
    sha256 "a250888753faa289e2997962fbb17c4960cbdb58575533ca6fceee68c224bdff"
  end

  def install
    virtualenv_install_with_resources
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/credactor --version")

    # A clean tree exits 0.
    (testpath/"clean").mkpath
    (testpath/"clean/ok.py").write "x = 1\n"
    system bin/"credactor", "--ci", testpath/"clean"

    # A planted credential exits 1 and is reported. The value must be masked to
    # its first four characters: the full secret never reaches any output
    # format, which is the property worth regression-testing on every bump.
    (testpath/"dirty").mkpath
    (testpath/"dirty/config.py").write %Q(aws_key = "AKIAIOSFODNN7EXAMPLE"\n)
    output = shell_output("#{bin}/credactor --ci --format json #{testpath}/dirty", 1)
    assert_match "\"count\": 1", output
    assert_match "pattern:AWS access key", output
    assert_match "AKIA[REDACTED]", output
    refute_match "AKIAIOSFODNN7EXAMPLE", output
  end
end
