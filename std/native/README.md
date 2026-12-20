# Staged native dependencies

Android/Termux AArch64 shared libraries were staged from installed Termux
packages during development. They are **not included in the public distribution
archive** because the exact package provenance and complete licence notices have
not been verified. Do not redistribute this staged directory until the audit is
complete.

A third-party C library is not automatically a Vyron Native Interface (VNI)
module. Vyron still needs a VNI-compatible adapter, correct argument/result
marshaling, ownership rules, and loader integration. Each module manifest marks
`adapter_required = true` for this reason.

For the preliminary version and licensing inventory, see
`../../THIRD_PARTY_NOTICES.md`. Bundled Android libraries may have additional
Termux package dependencies; do not assume they are standalone.
