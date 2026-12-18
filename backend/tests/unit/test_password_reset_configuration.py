import pytest
from app.modules.auth.password_reset import _trusted_origin


@pytest.mark.parametrize(
    "origin",
    [
        "",
        "http://safra.example.com",
        "https://safra.example.com/downloads",
        "https://safra.example.com?redirect=https://elsewhere.example.com",
        "https://safra.example.com/#fragment",
        "https://name@safra.example.com",
        "https://safra.example.com:99999",
        "https://safra.example.com\\elsewhere.example.com",
    ],
)
def test_password_reset_origin_requires_a_bare_https_origin(origin):
    assert _trusted_origin(origin) is None


def test_password_reset_origin_normalizes_a_trailing_slash():
    assert _trusted_origin("https://safra.example.com/") == "https://safra.example.com"
