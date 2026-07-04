#!/bin/bash
ver="bash-a0.2.0"

# no command
if [ "$#" = 0 ]; then
    echo "nst: No command. Use -h for help."

# help page
elif [ "$1" = "-h" ] || [ "$1" = "h" ] || [ "$1" = "help" ] || [ "$1" = "--help" ]; then
    echo "nest package manager help page -- version: $ver"
    echo ""
    echo "Arguments"
    echo "  -i    Installs a package"

# installation
elif [[ $1 == "-i" || $1 == "i" || $1 == "install" ]]; then
    echo "nest installation"

    if (( $# < 2 )); then
        echo "nst: No package specified."
        exit 1
    fi

    package="$2"

    if [[ $package == *".epk" ]]; then
        echo "fileinstall detected."

        # does the file exist
        if [[ ! -f $package ]]; then
            echo "nst: File not found: $package"
            exit 1
        fi

        # create a name for /tmp
        package_name="$(basename -- "$package")"
        package_name="${package_name//[^a-zA-Z0-9._-]/_}"

        timestamp="$(date '+%Y-%m-%d_%H-%M-%S')"

        # add random characters to prevent collisions
        tmpdir="$(mktemp -d "/tmp/nest-${timestamp}-${package_name}.XXXXXX")"

        if [[ -z $tmpdir || ! -d $tmpdir ]]; then
            echo "nst: Could not create temporary directory."
            exit 1
        fi

        # remove the temporary directory later
        cleanup() {
            if [[ -n ${tmpdir:-} && -d $tmpdir ]]; then
                rm -rf -- "$tmpdir"
            fi
        }

        trap cleanup EXIT INT TERM

        echo "Temporary directory: $tmpdir"

        # -t lists the archive without extracting it
        # if fails the file is not a readable tar archive
        if ! tar -tf "$package" >/dev/null 2>&1; then
            echo "This is not an Eclipse Linux package!"
            exit 1
        fi

        # reject entries trying to escape the temporary directory
        while IFS= read -r archive_path; do
            case "$archive_path" in
                /*|../*|*/../*|*/..)
                    echo "nst: Unsafe path found in package: $archive_path"
                    exit 1
                    ;;
            esac
        done < <(tar -tf "$package")

        # extract the package into the temporary directory
        if ! tar -xf "$package" -C "$tmpdir"; then
            echo "This is not an Eclipse Linux package!"
            exit 1
        fi

        # meta.json check
        if [[ ! -f "$tmpdir/meta.json" ]]; then
            echo "meta.json not found. Is this an Eclipse Linux package?"
            exit 1
        fi

        echo "meta.json found."

        # self explainatory
        allowed_directories=(
            bin
            sbin
            lib
            lib64
            usr
            etc
            var
            opt
            boot
        )

        conflict_found=0

        # check every path
        for top_directory in "${allowed_directories[@]}"; do
            source_root="$tmpdir/$top_directory"

            [[ -e $source_root ]] || continue

            if [[ ! -d $source_root || -L $source_root ]]; then
                echo "nst: Invalid package entry: $top_directory"
                exit 1
            fi

            while IFS= read -r -d '' source_path; do
                relative_path="${source_path#"$tmpdir"/}"
                destination="/$relative_path"

                if [[ -L $source_path ]]; then
                    if [[ -e $destination || -L $destination ]]; then
                        printf 'Conflict: %s already exists\n' "$destination"
                        conflict_found=1
                    fi

                elif [[ -d $source_path ]]; then
                    # existing directories are allowed because they can merge
                    # a directory conflicting with a file is not allowed
                    if [[ -e $destination && ! -d $destination ]]; then
                        printf 'Conflict: %s is not a directory\n' "$destination"
                        conflict_found=1
                    fi

                elif [[ -f $source_path ]]; then
                    if [[ -e $destination || -L $destination ]]; then
                        printf 'Conflict: %s already exists\n' "$destination"
                        conflict_found=1
                    fi

                else
                    echo "nst: Unsupported special file: $relative_path"
                    exit 1
                fi
            done < <(find "$source_root" -mindepth 1 -print0)
        done

        if (( conflict_found != 0 )); then
            echo "conflict detected. stopping"
            exit 1
        fi

        # need... root...
        if (( EUID != 0 )); then
            echo "nst: Installation requires root privileges."
            exit 1
        fi

        # start copying
        for top_directory in "${allowed_directories[@]}"; do
            source_root="$tmpdir/$top_directory"

            [[ -d $source_root && ! -L $source_root ]] || continue

            mkdir -p -- "/$top_directory"

            if ! cp -a -- "$source_root/." "/$top_directory/"; then
                echo "nst: Failed while copying $top_directory."
                exit 1
            fi
        done

        echo "Package installed successfully."

    else
        echo "repoinstall detected."
        echo "repositories are not supported by this prototype."
    fi

else
    echo "nst: invalid argument."
fi