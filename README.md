# Nest

Nest is an experimental package manager prototype for Eclipse Linux, written in Bash.

On the systemd edition of Eclipse Linux, starting with versions newer than `a0.1.0`, Nest can be enabled by creating a symbolic link from `/opt/nst.sh` to `/usr/bin/nst`:

```
ln -s /opt/nst.sh /usr/bin/nst
```

After that, Nest can be run with:

```
nst
```


## Current features

* Installing local `.epk` package files
* Removing installed packages (WIP)

## Usage

```bash
nst install ./package.epk
```

Short forms are also supported:

```bash
nst -i ./package.epk
nst i ./package.epk
```
