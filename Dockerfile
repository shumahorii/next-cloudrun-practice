# ベースイメージ
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

# ランタイム
FROM node:20-alpine
WORKDIR /app
COPY --from=builder /app ./
ENV PORT=8080
EXPOSE 8080
CMD ["npm", "start"]
