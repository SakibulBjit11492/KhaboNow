-- 00_git_bootstrap.sql : run ONCE by hand as ACCOUNTADMIN (not part of the 01→05 deploy)
-- ⚠️ Placeholder only: never commit a real token.

CREATE DATABASE IF NOT EXISTS KHABONOW_DB;
CREATE SCHEMA IF NOT EXISTS KHABONOW_DB.OPS;

-- GitHub fine-grained token (KhaboNow repo only, Contents: Read and write)
CREATE OR REPLACE SECRET KHABONOW_DB.OPS.GH_PAT
  TYPE = PASSWORD
  USERNAME = 'SakibulBjit11492'
  PASSWORD = '<github-fine-grained-token>';

CREATE OR REPLACE API INTEGRATION KHABONOW_GIT_API
  API_PROVIDER = git_https_api
  API_ALLOWED_PREFIXES = ('https://github.com/SakibulBjit11492/')
  ALLOWED_AUTHENTICATION_SECRETS = ALL
  ENABLED = TRUE;

-- Read-only clone used by EXECUTE IMMEDIATE FROM
CREATE OR REPLACE GIT REPOSITORY KHABONOW_DB.OPS.TEAM_REPO
  API_INTEGRATION = KHABONOW_GIT_API
  GIT_CREDENTIALS = KHABONOW_DB.OPS.GH_PAT
  ORIGIN = 'https://github.com/SakibulBjit11492/KhaboNow.git';

ALTER GIT REPOSITORY KHABONOW_DB.OPS.TEAM_REPO FETCH;
LS @KHABONOW_DB.OPS.TEAM_REPO/branches/main/members/SakibulBjit11492/sql/;
