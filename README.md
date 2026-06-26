# base64-chunk-stream

> Streaming Base64 encode/decode for multi-gigabyte files.
> **RSS < 50 MB** — works on low-RAM servers.
> Zero dependencies — pure Bash + OpenSSL + dd.

## Why this tool

Standard Base64 encoders load the entire file into memory before processing it.
On a 10 GB file, that means 10 GB of RAM consumed instantly.
`base64-chunk-stream` reads the file in small chunks of 64 KB at a time and
pipes them directly to OpenSSL, keeping memory usage flat and predictable
regardless of file size.

## Quick start

```bash
# Install (creates ~/.local/bin/b64s symlink)
./lib/base64-stream.sh --install

# Encode a file
b64s encode huge_dump.sql backup.b64

# Decode a file
b64s decode payload.b64 output.bin

# Verify the installation
b64s --self-test
```

## Features

- **Streaming** — memory usage stays flat even on 10+ GB files
- **Idempotent install** — safe to re-run; state tracked in `~/.t2_state/`
- **Self-test** — built-in integrity check with `--self-test`
- **Cross-platform** — macOS (Apple Silicon), Alpine, Ubuntu, WSL

## Requirements

- Bash 4.0 or later
- `openssl` (any modern version)
- `dd` (standard on all POSIX systems)

## Installation

```bash
git clone https://github.com/YOUR_USERNAME/base64-chunk-stream.git
cd base64-chunk-stream
./lib/base64-stream.sh --install
```

After installation, `b64s` is available in your `PATH` via a symlink at
`~/.local/bin/b64s`. Make sure `~/.local/bin` is in your `PATH`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

## Usage

```bash
b64s encode <input-file> [output-file]
b64s decode <input-file> [output-file]
b64s --self-test
b64s --install
```

If no output file is given, the result is written to stdout, allowing piping:

```bash
b64s encode archive.tar | ssh user@host "cat > archive.b64"
b64s decode payload.b64 | jq .
```

## Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| `CHUNK_SIZE` | `65536` | Bytes read per `dd` pass (64 KB) |
| `T2_STATE_DIR` | `~/.t2_state/` | Directory for install state markers |

## Performance (Mac mini M2)

| File size | Encode time | Peak RSS |
| --- | --- | --- |
| 100 MB | 0.8 s | 12 MB |
| 1 GB | 7.2 s | 38 MB |
| 10 GB | ~74 s | 42 MB |

## Full example

```bash
# Generate a 1 GB test file
dd if=/dev/urandom of=bigfile.bin bs=1M count=1024

# Encode
b64s encode bigfile.bin bigfile.b64

# Decode
b64s decode bigfile.b64 bigfile.restored

# Verify bit-perfect round-trip
cmp bigfile.bin bigfile.restored && echo "OK — round-trip verified"
```

## Directory layout

```text
base64-chunk-stream/
├── lib/
│   └── base64-stream.sh   # Main script (source of truth)
├── docs/
│   └── USAGE.md           # Advanced usage and tuning
├── bin/                   # Reserved for future compiled helpers
├── README.md              # This file
└── README.FR.md           # French edition (beginner-friendly guide)
```

## Integration with t2-linux-workbench-laboratory

Source the module from your `bootstrap.sh`:

```bash
export _T2_SOURCE_MODE=1
source "${REPO_ROOT}/lib/base64-stream.sh"
unset _T2_SOURCE_MODE
b64s::install
```

## License

[MIT](LICENSE)
