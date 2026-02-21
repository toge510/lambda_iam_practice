# lambda_iam_practice

## 準備

### Installation

* aws cli
* terraform

### tfstate 用の S3 を作成

```bash
YOUR_NAME="toge510"

CURRENT_TIME=$(date +"%Y%m%d%H%M%S")
BUCKET_NAME="tfstate-${YOUR_NAME}-${CURRENT_TIME}"
echo "$BUCKET_NAME"

aws s3api create-bucket \
  --bucket "$BUCKET_NAME" \
  --region ap-northeast-1 \
  --create-bucket-configuration LocationConstraint=ap-northeast-1
```

### main.tf を変更

`./terraform/main.tf`の 3 行目を変更

```bash
terraform {
  backend "s3" {
    bucket  = "tfstate-toge510-20250721182240" <- ここを更新
    key     = "terraform.tfstate"
    region  = "ap-northeast-1"
    encrypt = true
  }
}
```
## Terraformによるインフラ構築

### 使い方

#### 1. Lambda関数の実行

以下のコマンドを実行してLambda関数をトリガーする。
これにより、S3バケットに新しいテキストファイルが作成される。

```
aws lambda invoke --function-name source_lambda response.json
```

#### 2. S3バケットの確認

以下のコマンドを実行して、ファイルがS3バケットにアップロードされていることを確認する。
`<BUCKET_NAME>` の部分は、`terraform output s3_bucket_name` を実行して表示される実際のバケット名に置き換えること。

```
aws s3 ls s3://<BUCKET_NAME>/
```
