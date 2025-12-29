#!/bin/sh

compact=0
pretty=0
file=""

# parse arguments
for arg in "$@"; do
    case "$arg" in
        -c|--compact) compact=1 ;;
        -p|--pretty) pretty=1 ;;
        *) file="$arg" ;;
    esac
done

# default to current directory if no file
if [ -z "$file" ]; then
    file="."
fi

# main stripping awk program
STRIP_AWK='
BEGIN {
    in_struct = 0
    in_impl = 0
    in_fn_sig = 0
    brace_count = 0
    skip_use = 0
    printed_first = 0
}

function print_line(line) {
    if (!printed_first && line ~ /^$/) return
    print line
    printed_first = 1
}

/^\s*use / {
    if (index($0, "{") > 0 && index($0, "};") == 0) skip_use = 1
    next
}

skip_use { if (index($0, "};") > 0) skip_use = 0; next }
/^\s*#/ { next }

# Structs
/^(pub )?struct / { in_struct=1; print_line($0); next }
/^\}/ && in_struct { print_line($0); in_struct=0; next }
in_struct { print_line($0); next }

# Impl blocks
/^(impl )/ { in_impl=1; print_line($0); next }
/^\}/ && in_impl && brace_count==0 { print_line($0); in_impl=0; next }

# Functions inside impl
in_impl && !in_fn_sig && /^\s*(pub(\([^)]*\))?[[:space:]]+)?(async[[:space:]]+)?fn[[:space:]]+/ {
    fn_sig=$0; in_fn_sig=1
    if (index($0,"{")>0) {
        if (index($0,"}")>index($0,"{")) { sub(/\{.*\}/,"{ ... }",fn_sig); print_line(fn_sig); in_fn_sig=0 }
        else { print_line(fn_sig); print_line("        ..."); print_line("    }"); brace_count=1; in_fn_sig=0 }
    }
    next
}

in_fn_sig { fn_sig=fn_sig "\n"$0; if(index($0,"{")>0){print_line(fn_sig); print_line("        ..."); print_line("    }"); brace_count=1; in_fn_sig=0} next }

# Skip function body
brace_count>0 { brace_count += gsub("{","{") - gsub("}","}"); next }

# Top-level functions
!/^\s*use/ && /^\s*(pub(\([^)]*\))?[[:space:]]+)?(async[[:space:]]+)?fn[[:space:]]+/ {
    fn_sig=$0; in_fn_sig=1
    if(index($0,"{")>0){
        if(index($0,"}")>index($0,"{")) { sub(/\{.*\}/,"{ ... }",fn_sig); print_line(fn_sig); in_fn_sig=0 }
        else { print_line(fn_sig); print_line("    ..."); print_line("}"); brace_count=1; in_fn_sig=0 }
    }
    next
}

{ print_line($0) }
'

# compacting awk program
COMPACT_AWK='
BEGIN { RS=""; ORS="\n" }
{
    line = $0
    gsub(/\{\n[ \t]*\.\.\.\n[ \t]*\}/, "{ ... }", line)
    while(match(line, /\([^\(\)]*\n[^\(\)]*\)/)){
        tmp=substr(line,RSTART,RLENGTH)
        gsub(/\n[ \t]*/,"",tmp)
        line=substr(line,1,RSTART-1) tmp substr(line,RSTART+RLENGTH)
    }
    gsub(/, *\)/,")",line)
    gsub(/\n[ \t]*\n/,"\n",line)
    print line
}
'

process_file() {
    awk -f <(echo "$STRIP_AWK") "$1" |
    if [ "$compact" -eq 1 ]; then
        awk -f <(echo "$COMPACT_AWK")
    else
        cat
    fi |
    if [ "$pretty" -eq 1 ]; then
        bat -l rust --style=plain --paging=never --color=always
    else
        cat
    fi
}

# process file or directory
if [ -f "$file" ]; then
    process_file "$file"
elif [ -d "$file" ]; then
    find "$file" -path "$file/target" -prune -o -name "*.rs" -type f -print |
    while read -r f; do
        process_file "$f"
    done
else
    echo "Error: $file is not a file or directory"
    exit 1
fi
