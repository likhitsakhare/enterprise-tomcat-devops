
#!/bin/bash
set -euo pipefail

PROJECT_ID="tomcat-project-516306"
REGION="asia-south1"
REPO="likhitsakhare/enterprise-tomcat-devops"
POOL="github-pool"
PROVIDER="github-provider"

gcloud config set project "$PROJECT_ID"

PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" \
    --format="value(projectNumber)")

REPO_ID=$(gh api "repos/$REPO" --jq '.id')
OWNER_ID=$(gh api "repos/$REPO" --jq '.owner.id')

CI_SA="github-ci-sa@${PROJECT_ID}.iam.gserviceaccount.com"
CD_SA="github-cd-sa@${PROJECT_ID}.iam.gserviceaccount.com"
APP_SA="tomcat-prod-sa@${PROJECT_ID}.iam.gserviceaccount.com"

# Enable required APIs
gcloud services enable \
    iam.googleapis.com \
    iamcredentials.googleapis.com \
    sts.googleapis.com \
    cloudresourcemanager.googleapis.com

# Create CI and CD identities
gcloud iam service-accounts create github-ci-sa \
    --display-name="GitHub CI Publisher"

gcloud iam service-accounts create github-cd-sa \
    --display-name="GitHub CD Deployer"

# CI can publish WAR and Docker artifacts
for repository in tomcat-war-repo tomcat-docker-repo; do
    gcloud artifacts repositories add-iam-policy-binding \
        "$repository" \
        --location="$REGION" \
        --member="serviceAccount:$CI_SA" \
        --role="roles/artifactregistry.writer"
done

# CD permissions for our dedicated lab project
for role in \
    roles/viewer \
    roles/iam.securityReviewer \
    roles/compute.instanceAdmin.v1; do

    gcloud projects add-iam-policy-binding "$PROJECT_ID" \
        --member="serviceAccount:$CD_SA" \
        --role="$role" \
        --condition=None
done

gcloud artifacts repositories add-iam-policy-binding \
    tomcat-war-repo \
    --location="$REGION" \
    --member="serviceAccount:$CD_SA" \
    --role="roles/artifactregistry.reader"

# CD may attach only our application runtime identity
gcloud iam service-accounts add-iam-policy-binding "$APP_SA" \
    --member="serviceAccount:$CD_SA" \
    --role="roles/iam.serviceAccountUser"

# Terraform remote state access
gcloud storage buckets add-iam-policy-binding \
    "gs://${PROJECT_ID}-tomcat-tfstate" \
    --member="serviceAccount:$CD_SA" \
    --role="roles/storage.objectAdmin"

# Create Workload Identity Pool
gcloud iam workload-identity-pools create "$POOL" \
    --location=global \
    --display-name="GitHub Actions"

# Restrict authentication to our repository and workflows
CONDITION="assertion.repository_id == '${REPO_ID}' && assertion.repository_owner_id == '${OWNER_ID}' && ((assertion.event_name == 'push' && assertion.ref.startsWith('refs/tags/v') && assertion.workflow_ref.startsWith('${REPO}/.github/workflows/ci.yml@refs/tags/v')) || (assertion.event_name == 'workflow_dispatch' && assertion.ref == 'refs/heads/main' && assertion.workflow_ref == '${REPO}/.github/workflows/deploy.yml@refs/heads/main'))"

gcloud iam workload-identity-pools providers create-oidc \
    "$PROVIDER" \
    --location=global \
    --workload-identity-pool="$POOL" \
    --issuer-uri="https://token.actions.githubusercontent.com" \
    --attribute-mapping="google.subject=assertion.sub,attribute.repository_id=assertion.repository_id,attribute.repository_owner_id=assertion.repository_owner_id,attribute.workflow_ref=assertion.workflow_ref,attribute.event_name=assertion.event_name,attribute.ref=assertion.ref,attribute.pipeline=assertion.ref == 'refs/heads/main' ? 'deploy' : 'publish'" \
    --attribute-condition="$CONDITION"

POOL_PATH="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL}"

# Permit release builds to impersonate the publisher
gcloud iam service-accounts add-iam-policy-binding "$CI_SA" \
    --role="roles/iam.workloadIdentityUser" \
    --member="principalSet://iam.googleapis.com/${POOL_PATH}/attribute.pipeline/publish"

# Permit deployment workflow to impersonate the deployer
gcloud iam service-accounts add-iam-policy-binding "$CD_SA" \
    --role="roles/iam.workloadIdentityUser" \
    --member="principalSet://iam.googleapis.com/${POOL_PATH}/attribute.pipeline/deploy"

# Configure GitHub repository variables
gh variable set GCP_PROJECT_ID \
    --repo "$REPO" --body "$PROJECT_ID"

gh variable set GCP_REGION \
    --repo "$REPO" --body "$REGION"

gh variable set GCP_WIF_PROVIDER \
    --repo "$REPO" \
    --body "${POOL_PATH}/providers/${PROVIDER}"

gh variable set GCP_CI_SA \
    --repo "$REPO" --body "$CI_SA"

gh variable set GCP_CD_SA \
    --repo "$REPO" --body "$CD_SA"

echo "CI/CD authentication setup completed."

