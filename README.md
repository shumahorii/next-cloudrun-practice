# 🚀 Next.js → Cloud Run デプロイ手順書（Mac 対応）

## 🧩 前提条件
- macOS（M1/M2含む）
- Node.js / npm / Docker / gcloud CLI がインストール済み
- GCPプロジェクト作成済み（例：`bread-engineer-sample`）

## 🪜 手順 1：Next.js プロジェクト作成

```bash
npx create-next-app@latest my-next-app
cd my-next-app
```

### 推奨設定
| 質問 | 回答例 |
|------|--------|
| TypeScript | Yes |
| ESLint | Yes |
| Tailwind | No（後で導入可） |
| src/ dir | Yes |
| App Router | Yes |

## 🪜 手順 2：`package.json` 修正

Cloud Run の `$PORT` に対応するため：

```json
"scripts": {
  "dev": "next dev",
  "build": "next build",
  "start": "next start -p ${PORT:-8080}"
}
```

## 🪜 手順 3：`Dockerfile` 作成

プロジェクト直下（`package.json`と同じ階層）に配置👇

```dockerfile
# --- Build Stage ---
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

# --- Runtime Stage ---
FROM node:20-alpine
WORKDIR /app
COPY --from=builder /app ./
ENV PORT=8080
EXPOSE 8080
CMD ["npm", "start"]
```

## 🪜 手順 4：ローカル動作確認

```bash
docker buildx build --platform linux/amd64 -t nextjs-app .
docker run -p 8080:8080 nextjs-app
```

ブラウザで [http://localhost:8080](http://localhost:8080) にアクセス  
→ ページが表示されればOK ✅

## 🪜 手順 5：GCP 認証と設定

```bash
gcloud auth login
gcloud config set project bread-engineer-sample
gcloud config set run/region asia-northeast1
```

## 🪜 手順 6：Artifact Registry に Push

```bash
# 初回のみリポジトリ作成
gcloud artifacts repositories create nextjs-repo   --repository-format=docker   --location=asia-northeast1

# Docker 認証設定
gcloud auth configure-docker asia-northeast1-docker.pkg.dev

# タグ付けして push
docker tag nextjs-app asia-northeast1-docker.pkg.dev/bread-engineer-sample/nextjs-repo/nextjs-app:latest
docker push asia-northeast1-docker.pkg.dev/bread-engineer-sample/nextjs-repo/nextjs-app:latest
```

## 🪜 手順 7：Cloud Run にデプロイ

```bash
gcloud run deploy nextjs-app   --image asia-northeast1-docker.pkg.dev/bread-engineer-sample/nextjs-repo/nextjs-app:latest   --platform managed   --region asia-northeast1   --allow-unauthenticated
```

> ✅ 出力の「Service URL: https://nextjs-app-xxxx.a.run.app」を開く  
> → Next.js が Cloud Run 上で動作していれば成功🎉

## 🪜 手順 8：不要コンテナの削除（ローカル）

```bash
docker stop $(docker ps -q)
docker container prune
docker image prune -a
```

## ⚠️ M1/M2 Mac 特有の注意点

| 項目 | 対応 |
|------|------|
| CPUアーキテクチャ | Cloud Run は x86_64（amd64）固定 |
| 対応方法 | `docker buildx build --platform linux/amd64` を必ず指定 |
| よくあるエラー | `exec format error` → ARMビルドを使ってしまった |

## ✅ 成功チェックリスト

| チェック項目 | 確認方法 |
|---------------|-----------|
| Cloud Run サービスが稼働中 | `gcloud run services list` |
| ブラウザアクセス成功 | Cloud Run URL でNext.jsページが表示される |
| ログ | 「ready: started server on 0.0.0.0:8080」が出ている |

## 🌱 次に進むおすすめ
- 環境変数設定：`gcloud run services update ... --update-env-vars`
- 独自ドメイン設定
- Cloud Build / GitHub Actions による自動デプロイ
