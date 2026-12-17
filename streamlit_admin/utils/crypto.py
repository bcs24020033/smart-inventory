"""Cryptographic utilities 100% compatible with Smart Inventory Node.js backend (`crypto.js`).

Password hash format:
    scrypt$<N>$<r>$<p>$<salt_hex>$<derived_hex>
Note: Node's `crypto.scryptSync(password, salt, 64, {N, r, p})` UTF-8 encodes the hex
`salt` string directly as bytes, so Python uses `salt.encode("utf-8")` for exact parity.
"""

from __future__ import annotations

import hashlib
import hmac
import secrets
from datetime import datetime, timezone


SCRYPT_N = 16384
SCRYPT_R = 8
SCRYPT_P = 1
SCRYPT_KEYLEN = 64
SCRYPT_MAXMEM = 64 * 1024 * 1024
MIN_PASSWORD_LENGTH = 8
MAX_PASSWORD_LENGTH = 128

# Constant-parameter dummy scrypt hash used for timing equalization when an email is unknown.
DUMMY_SCRYPT_HASH = (
    "scrypt$16384$8$1$00112233445566778899aabbccddeeff$"
    + ("00" * SCRYPT_KEYLEN)
)


def generate_id(prefix: str) -> str:
    """Generate a URL-safe prefixed unique ID (e.g. `prd_...`, `tx_...`)."""
    return f"{prefix}_{secrets.token_hex(12)}"


def utc_now_iso() -> str:
    """Return current UTC ISO-8601 timestamp with millisecond precision and Z suffix."""
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def sha256_hex(value: str) -> str:
    return hashlib.sha256(value.encode("utf-8")).hexdigest()


def hash_password(password: str) -> str:
    """Hash a password using scrypt with parameters matching `backend/src/security/crypto.js`."""
    if not isinstance(password, str) or len(password) < MIN_PASSWORD_LENGTH:
        raise ValueError(f"Password must be at least {MIN_PASSWORD_LENGTH} characters long.")
    if len(password) > MAX_PASSWORD_LENGTH:
        raise ValueError(f"Password must be at most {MAX_PASSWORD_LENGTH} characters long.")
    salt = secrets.token_hex(16)
    derived = hashlib.scrypt(
        password.encode("utf-8"),
        salt=salt.encode("utf-8"),
        n=SCRYPT_N,
        r=SCRYPT_R,
        p=SCRYPT_P,
        maxmem=SCRYPT_MAXMEM,
        dklen=SCRYPT_KEYLEN,
    ).hex()
    return f"scrypt${SCRYPT_N}${SCRYPT_R}${SCRYPT_P}${salt}${derived}"


def verify_password(password: str, stored_hash: str) -> bool:
    """Verify a plaintext password against a stored `scrypt$...` hash in constant time."""
    if not password or not stored_hash or not isinstance(password, str) or not isinstance(stored_hash, str):
        return False
    if len(password) > MAX_PASSWORD_LENGTH:
        return False
    parts = stored_hash.split("$")
    if len(parts) != 6 or parts[0] != "scrypt":
        return False
    try:
        n = int(parts[1])
        r = int(parts[2])
        p = int(parts[3])
        salt_str = parts[4]
        expected_bytes = bytes.fromhex(parts[5])
        if n <= 0 or r <= 0 or p <= 0 or not expected_bytes:
            return False
        derived = hashlib.scrypt(
            password.encode("utf-8"),
            salt=salt_str.encode("utf-8"),
            n=n,
            r=r,
            p=p,
            maxmem=max(SCRYPT_MAXMEM, 128 * n * r * 2),
            dklen=len(expected_bytes),
        )
        return hmac.compare_digest(derived, expected_bytes)
    except (ValueError, TypeError):
        return False
