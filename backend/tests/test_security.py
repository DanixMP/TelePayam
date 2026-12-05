from app.core.config import get_settings
from app.core.security import (
    decrypt_text,
    encrypt_text,
    normalize_phone,
)


def test_phone_normalization():
    assert normalize_phone("0912 123 4567") == "+989121234567"
    assert normalize_phone("+98 912 123 4567") == "+989121234567"


def test_encryption_round_trip_does_not_contain_plaintext():
    settings = get_settings()
    encrypted = encrypt_text("private message", settings)
    assert "private message" not in encrypted
    assert decrypt_text(encrypted, settings) == "private message"
