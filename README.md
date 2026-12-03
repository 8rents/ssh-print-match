# `./bin/ssh-print-match.sh`

Compares a SSH keys fingerprint to a fingerprint file.'


## Usage 

You can symlink this script to your bin folder or just run it from here.

### With 2 parameters

- parameter 1 is the fingerprint file
- parameter 2 is the ssh key

```
ssh-print-match ed25519.fingerprint ed25519.pub
```

Compares fingerprint file to running the keys fingerprint

example:

```
ssh-print-match ed25519
```

Looks for:

- ./ed25519.fingerprint
- ./ed25519.pub

The fingerprint file and key must be in the same folder. If not, output an error.

The fingerprint file can be run against the public or private key of the keypair. Both will return the same fingerprint.

This will check if the fingerprint file is correct. It will return either:

## Options

- `-h` , `--help` - Shows help page
- `-v`, `--version` - Displays semantic version number and last modification dat

### Match


```
✅  <fingerprint file> and <key file> match
```

or

### Not A Match

```
❌	NOT A MATCH!
	<fingerprint file>
	DOES NOT MATCH WITH
	<key file>

	You should be careful trusting these keys!

	Key Fingerprint Output:

256 SHA256:S4xIc8Zuq2nWmSa4KPTlvxiz/300HE0SaUUvbEp3CjI u0_a169@localhost (ED25519)

	Fingerprint File Contents:

256 SHA256:omfgwtfZuq2kfieeSa4KPTlvxiz/300HE0SaUUvbEp3CjI u0_a169@localhost (ED25519)

```

## Script flow

### Usage: with one parameter

If the ssh key and q fingerprint file are in the same folder:

ssh-print-match

Takes q keyfile and an ssh key as a parameter.

1. Gets the encryption type from the fingerprint file
2. Stores contents of fingerprimt file in a variable
3. Runs `ssh-keygen -l -f $2`on the second parameter (ssh-key) using the correct encryption type.
4. Outputs match or not a match screens (see above)