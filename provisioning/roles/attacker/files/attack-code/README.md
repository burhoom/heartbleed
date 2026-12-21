# attack.py — Heartbleed (CVE-2014-0160) tester / exploit

Originally from https://gist.github.com/eelsivart/10174134, modified by Haichao Zhang for the
SEED Heartbleed lab. The author disclaims copyright to the source. **Python 2.** Ships here only
to drive the deliberately vulnerable TLS service inside this training sandbox.

## Usage

```
$ ./attack.py www.heartbleedlabelgg.com -p 9443
```

The service in this lab listens on TCP **9443**, so always pass `-p 9443` (the default in the
script is 443). Useful options:

| Option            | Meaning                                                             |
|-------------------|---------------------------------------------------------------------|
| `-p, --port`      | TCP port to hit (**use 9443 here**)                                 |
| `-l, --length`    | Declared heartbeat payload length (default `0x4000`). Shrink it to see the benign boundary. |
| `-n, --num`       | Number of connect/leak loops (raise it to catch more memory)        |
| `-v, --verbose`   | Verbose protocol trace                                              |
| `-x, --hexdump`   | Hex + ASCII dump of leaked memory                                   |
| `-a FILE`         | Append the ASCII of leaked memory to FILE                           |

## Examples used in the tasks

```
# Task 1/2 — leak server memory, dump readable ASCII to a file you can grep:
$ ./attack.py www.heartbleedlabelgg.com -p 9443 -n 20 -a loot.txt
$ grep -a FLAG loot.txt

# Task 2 — watch the benign boundary by shrinking the declared length:
$ ./attack.py www.heartbleedlabelgg.com -p 9443 -l 0x015B
$ ./attack.py www.heartbleedlabelgg.com -p 9443 --length 83
```

If the server is **patched** (Task 3), the script prints
`Server processed malformed heartbeat, but did not return any extra data.`
or reports it is not vulnerable — that is the success condition for the fix.
