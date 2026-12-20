# Vyron — public distribution

**The language where code can only do what it declares.**

Vyron is a closed-source programming language, virtual machine and JIT
(KyronJIT) built around **trust in what you run**: capability declarations,
a user-defined sandbox policy, and verified bytecode.

This repository contains everything you need to **use** Vyron for free:
binary releases, the standard library, documentation, examples, SDK headers and
installers. The Vyron compiler/VM source code is private.

## Run AI-written code safely

```sh
curl -fsSL https://raw.githubusercontent.com/vyron-official/Vyron-Public/main/packaging/agent-setup.sh | sh
vyron-agent -c 'println(6 * 7)'
```

See `docs/AGENTS.md` for policies and options, and `docs/LICENSING.md` for licensing in plain language.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/vyron-official/Vyron-Public/main/packaging/install.sh | sh
```

Windows (PowerShell): `packaging\install.ps1`. Or download a release archive and
verify it against `SHA256SUMS-<version>.txt`.

## Licence

Free for non-commercial use. **Commercial use requires a paid licence.**
Copying, forking, modifying, redistributing or rebranding Vyron is not
permitted. See [LICENSE](LICENSE) (Vyron Commercial License 1.0).

## Start here

[GET_STARTED.md](GET_STARTED.md) · [docs/SPECIFICATION.md](docs/SPECIFICATION.md) ·
[docs/SANDBOX.md](docs/SANDBOX.md) · [docs/SHELL.md](docs/SHELL.md) ·
[CHANGELOG.md](CHANGELOG.md)

This repository is generated automatically from the private source repository;
pull requests cannot be accepted here. Report issues using the issue tracker.
