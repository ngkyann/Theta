# Theta MindFlow AI — Backend Proxy

Backend proxy giữ `GEMINI_API_KEY` ở phía server (biến môi trường / secret), sử dụng model `gemini-3.5-flash-lite` trên Google AI Studio với JSON có cấu trúc.

## Lựa chọn 1: Chạy nhanh trên máy với Node.js (Node 18+, không cần cài package)

```powershell
cd backend/node-proxy
$env:GEMINI_API_KEY="AIza..."
npm start
```

- Endpoint mặc định: `http://localhost:8787/chat`
- Kiểm tra sức khỏe & model: `http://localhost:8787/health`

## Lựa chọn 2: Deploy miễn phí lên Cloudflare Workers

```bash
cd backend/cloudflare-worker
npx wrangler secret put GEMINI_API_KEY
npx wrangler deploy
```
