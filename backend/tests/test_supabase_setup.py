"""Tests for T015 Supabase schema migration, RLS policies, storage bucket, and config."""

from __future__ import annotations

from datetime import UTC, datetime
from pathlib import Path
from uuid import uuid4

import pytest
from pydantic import ValidationError

from app.config.supabase import load_supabase_settings
from app.schemas.contracts import RecognitionDomain
from app.schemas.supabase import ConsentRecord, TrainingContributionCreate

REPO_ROOT = Path(__file__).resolve().parents[2]
MIGRATION_PATH = (
    REPO_ROOT / "supabase" / "migrations" / "202611290001_initial_auth_rls_storage.sql"
)
CONFIG_TOML_PATH = REPO_ROOT / "supabase" / "config.toml"
ENV_EXAMPLE_PATH = REPO_ROOT / ".env.example"


def test_supabase_files_exist() -> None:
    assert CONFIG_TOML_PATH.is_file()
    assert MIGRATION_PATH.is_file()
    assert ENV_EXAMPLE_PATH.is_file()


def test_migration_enforces_rls_and_private_storage() -> None:
    sql = MIGRATION_PATH.read_text(encoding="utf-8").lower()

    for table in (
        "public.profiles",
        "public.consent_records",
        "public.training_contributions",
    ):
        assert f"create table if not exists {table}" in sql
        assert f"alter table {table} enable row level security;" in sql
        assert f"alter table {table} force row level security;" in sql

    # Cascade delete on account removal (HLD §7.4, SRS NFR-26)
    assert sql.count("references auth.users (id) on delete cascade") >= 3

    # Consent-gated training insert & private bucket isolation
    assert (
        "domain in ('text', 'packaged_product', 'prepared_food', "
        "'flora_fauna', 'equation')"
    ) in sql
    assert "c.consent_scope = 'training_contribution'" in sql
    assert "c.granted = true" in sql
    assert "'training-images'" in sql
    assert "(storage.foldername(name))[1] = auth.uid()::text" in sql


def test_env_example_contains_expected_keys_without_secrets() -> None:
    content = ENV_EXAMPLE_PATH.read_text(encoding="utf-8")
    for key in (
        "SUPABASE_URL=",
        "SUPABASE_ANON_KEY=",
        "SUPABASE_SERVICE_ROLE_KEY=",
        "SUPABASE_TRAINING_BUCKET=",
    ):
        assert key in content
    assert "eyJ" not in content


def test_load_supabase_settings_unconfigured_and_valid() -> None:
    assert load_supabase_settings({}) is None

    settings = load_supabase_settings(
        {
            "SUPABASE_URL": "https://example.supabase.co/",
            "SUPABASE_ANON_KEY": "anon-test-token",
        }
    )
    assert settings is not None
    assert settings.url == "https://example.supabase.co"
    assert settings.rest_url == "https://example.supabase.co/rest/v1"
    assert settings.auth_url == "https://example.supabase.co/auth/v1"
    assert settings.storage_url == "https://example.supabase.co/storage/v1"


def test_load_supabase_settings_rejects_insecure_remote_url() -> None:
    with pytest.raises(ValidationError):
        load_supabase_settings(
            {
                "SUPABASE_URL": "http://remote.supabase.co",
                "SUPABASE_ANON_KEY": "anon-test-token",
            }
        )


def test_consent_and_training_contribution_contracts() -> None:
    uid = uuid4()
    cid = uuid4()
    now = datetime.now(UTC)

    consent = ConsentRecord(
        id=cid,
        user_id=uid,
        consent_scope="training_contribution",
        policy_version="v1.0",
        granted=True,
        granted_at=now,
    )
    assert consent.granted is True

    with pytest.raises(ValidationError):
        ConsentRecord(
            id=cid,
            user_id=uid,
            consent_scope="training_contribution",
            policy_version="v1.0",
            granted=False,
            granted_at=now,
            revoked_at=None,
        )

    valid_contrib = TrainingContributionCreate(
        user_id=uid,
        consent_id=cid,
        domain="flora_fauna",
        storage_path=f"{uid}/sample.jpg",
        sha256_digest="a" * 64,
        mime_type="image/jpeg",
        byte_size=2048,
    )
    assert valid_contrib.exif_stripped is True

    with pytest.raises(ValidationError):
        TrainingContributionCreate(
            user_id=uid,
            consent_id=cid,
            domain="flora_fauna",
            storage_path=f"{uuid4()}/sample.jpg",
            sha256_digest="a" * 64,
            mime_type="image/jpeg",
            byte_size=2048,
        )


@pytest.mark.parametrize(
    "domain",
    [
        RecognitionDomain.PACKAGED_PRODUCT.value,
        RecognitionDomain.PREPARED_FOOD.value,
    ],
)
def test_training_contribution_accepts_recognition_domain_values(domain: str) -> None:
    uid = uuid4()
    contribution = TrainingContributionCreate.model_validate(
        {
            "user_id": uid,
            "consent_id": uuid4(),
            "domain": domain,
            "storage_path": f"{uid}/sample.jpg",
            "sha256_digest": "a" * 64,
            "mime_type": "image/jpeg",
            "byte_size": 2048,
        }
    )

    assert contribution.domain == domain


@pytest.mark.parametrize("domain", ["product", "food"])
def test_training_contribution_rejects_legacy_domain_values(domain: str) -> None:
    uid = uuid4()

    with pytest.raises(ValidationError):
        TrainingContributionCreate.model_validate(
            {
                "user_id": uid,
                "consent_id": uuid4(),
                "domain": domain,
                "storage_path": f"{uid}/sample.jpg",
                "sha256_digest": "a" * 64,
                "mime_type": "image/jpeg",
                "byte_size": 2048,
            }
        )
