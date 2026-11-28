FROM node:22-alpine

WORKDIR /app

# Cài dependency theo lockfile -> build lặp lại được (reproducible)
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY server.js ./

# Version được "nướng" vào image lúc build (CI truyền git SHA) để bước verify biết đúng bản nào đang chạy
ARG APP_VERSION=dev
ENV NODE_ENV=production \
    APP_VERSION=${APP_VERSION}

# Không chạy bằng root
USER node

EXPOSE 3000

HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=5 \
  CMD node -e "fetch('http://127.0.0.1:3000/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "server.js"]
