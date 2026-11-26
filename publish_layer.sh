#!/bin/bash
# Publish build/stockfish-python-layer.zip as a layer in your own AWS account.
# The zip is about 65 MB, over Lambda's 50 MB direct-upload limit, so it goes through an S3 bucket you own.
#
#   ./publish_layer.sh <s3-bucket-in-the-same-region> [region] [--public]
#
# --public lets every AWS account use the layer version (lambda:GetLayerVersion for "*").
set -euo pipefail
cd "$(dirname "$0")"
BUCKET=${1:?usage: ./publish_layer.sh <bucket> [region] [--public]}
REGION=${2:-us-east-1}
PUBLIC=${3:-}
ZIP=build/stockfish-python-layer.zip
[ -f "$ZIP" ] || ./build_layer.sh

KEY=layers/stockfish-python-layer-17.1.zip
aws s3 cp "$ZIP" "s3://$BUCKET/$KEY" --region "$REGION" --only-show-errors
ARN=$(aws lambda publish-layer-version --region "$REGION" --layer-name stockfish-17-python \
  --description "Stockfish 17.1 (avx2) at /opt/bin/stockfish + python-chess 1.11.2. GPL-3.0." \
  --license-info GPL-3.0-or-later --content "S3Bucket=$BUCKET,S3Key=$KEY" \
  --compatible-runtimes python3.12 python3.13 --compatible-architectures x86_64 \
  --query LayerVersionArn --output text)
echo "Published $ARN"

if [ "$PUBLIC" = "--public" ]; then
  VERSION=${ARN##*:}
  aws lambda add-layer-version-permission --region "$REGION" --layer-name stockfish-17-python \
    --version-number "$VERSION" --statement-id public-use --principal '*' --action lambda:GetLayerVersion >/dev/null
  echo "Layer version $VERSION is now usable by any AWS account."
fi
