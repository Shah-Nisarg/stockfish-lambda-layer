#!/bin/bash
# Publish build/stockfish-python-layer.zip as a layer in your own AWS account.
# The zip is about 81 MB, over Lambda's 50 MB direct-upload limit, so it goes through an S3 bucket you own.
#
#   ./publish_layer.sh <s3-bucket-in-the-same-region> [region] [--public]
#
# ARCH=arm64 publishes the ARM build (as layer stockfish-19-python-arm64).
# --public lets every AWS account use the layer version (lambda:GetLayerVersion for "*").
set -euo pipefail
cd "$(dirname "$0")"
BUCKET=${1:?usage: ./publish_layer.sh <bucket> [region] [--public]}
REGION=${2:-us-east-1}
PUBLIC=${3:-}
export ARCH=${ARCH:-x86_64}
SUFFIX=""
[ "$ARCH" = "x86_64" ] || SUFFIX="-$ARCH"
NAME=stockfish-19-python$SUFFIX
ZIP=build/stockfish-python-layer$SUFFIX.zip
[ -f "$ZIP" ] || ./build_layer.sh

KEY=layers/stockfish-python-layer-19$SUFFIX.zip
aws s3 cp "$ZIP" "s3://$BUCKET/$KEY" --region "$REGION" --only-show-errors
ARN=$(aws lambda publish-layer-version --region "$REGION" --layer-name "$NAME" \
  --description "Stockfish 19 (universal, $ARCH) at /opt/bin/stockfish + python-chess 1.11.2. GPL-3.0." \
  --license-info GPL-3.0-or-later --content "S3Bucket=$BUCKET,S3Key=$KEY" \
  --compatible-runtimes python3.12 python3.13 --compatible-architectures "$ARCH" \
  --query LayerVersionArn --output text)
echo "Published $ARN"

if [ "$PUBLIC" = "--public" ]; then
  VERSION=${ARN##*:}
  aws lambda add-layer-version-permission --region "$REGION" --layer-name "$NAME" \
    --version-number "$VERSION" --statement-id public-use --principal '*' --action lambda:GetLayerVersion >/dev/null
  echo "Layer version $VERSION is now usable by any AWS account."
fi
