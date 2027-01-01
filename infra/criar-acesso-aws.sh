#!/usr/bin/env bash
# Rode uma vez no CloudShell da AWS. Pode ser repetido sem dano.
# 1. Copia o site atual para uma pasta de backup.
# 2. Cria o papel que só a main deste repositório usa, sem chave fixa,
#    limitado à pasta do site e ao cache desta distribuição.
set -euo pipefail
CONTA=000185047928
BUCKET=fullstack-advocate-landing
PASTA=full-stack-advocate
DIST=E1ZUFSO9PN5GJF
PAPEL=github-fullstack-advocate
EMISSOR=token.actions.githubusercontent.com

[ "$(aws sts get-caller-identity --query Account --output text)" = "$CONTA" ] || { echo "Conta errada."; exit 1; }
aws iam get-open-id-connect-provider --open-id-connect-provider-arn "arn:aws:iam::$CONTA:oidc-provider/$EMISSOR" >/dev/null

if ! aws s3 ls "s3://$BUCKET/backup-20270101/completo/" >/dev/null 2>&1; then
  aws s3 sync "s3://$BUCKET/$PASTA/" "s3://$BUCKET/backup-20270101/completo/" --only-show-errors
fi
echo "Backup pronto."

confianca=$(cat <<J
{"Version":"2012-10-17","Statement":[{"Effect":"Allow",
"Principal":{"Federated":"arn:aws:iam::$CONTA:oidc-provider/$EMISSOR"},
"Action":"sts:AssumeRoleWithWebIdentity",
"Condition":{"StringEquals":{
"$EMISSOR:aud":"sts.amazonaws.com",
"$EMISSOR:repository_id":"1046986096",
"$EMISSOR:sub":["repo:guilherme-machado-ceo/fullstack-advocate:ref:refs/heads/main","repo:guilherme-machado-ceo@177177609/fullstack-advocate@1046986096:ref:refs/heads/main"]}}}]}
J
)
permissoes=$(cat <<J
{"Version":"2012-10-17","Statement":[
{"Effect":"Allow","Action":"s3:ListBucket","Resource":"arn:aws:s3:::$BUCKET","Condition":{"StringLike":{"s3:prefix":["$PASTA/*"]}}},
{"Effect":"Allow","Action":["s3:GetObject","s3:PutObject","s3:DeleteObject"],"Resource":"arn:aws:s3:::$BUCKET/$PASTA/*"},
{"Effect":"Allow","Action":["cloudfront:CreateInvalidation","cloudfront:GetInvalidation"],"Resource":"arn:aws:cloudfront::$CONTA:distribution/$DIST"}]}
J
)
if aws iam get-role --role-name "$PAPEL" >/dev/null 2>&1; then
  aws iam update-assume-role-policy --role-name "$PAPEL" --policy-document "$confianca"
else
  aws iam create-role --role-name "$PAPEL" --assume-role-policy-document "$confianca" --query Role.Arn --output text
fi
aws iam put-role-policy --role-name "$PAPEL" --policy-name publicar-site --policy-document "$permissoes"
echo "Acesso pronto."
