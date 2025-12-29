# rs-peek.sh

Print an overview of a Rust project's structure.

`rs-peek.sh` strips Rust function bodies and shows the structure of
your code.

---

## Installation

```
git clone https://github.com/Nqtural/rs-peek
mv rs-peek/rs-peek.sh ~/.local/bin/rs-peek.sh
rm -rf rs-peek
```

## Usage

```sh
rs-peek.sh [OPTIONS] <file_or_dir>
```

If no file is given, it defaults to the current directory and
recursively processes all `.rs` files. The `<file_or_dir>/target/` is
always skipped.

**Options:**
- `-c`/`--compact`:
    remove empty newlines, make all function declarations and stripped
    function bodies one line long
- `-p`/`--pretty`
    syntax-highlight using `bat`, requires `bat`
