/**
 * 在 Proxy 容器内生成运行配置；JSON 同时是合法 YAML，不依赖额外包。
 * 凭据通过序列化写入仅当前用户可读的临时文件，不改写持久配置或输出密钥。
 */
const fs = require('node:fs');

const config = JSON.parse(fs.readFileSync('/opt/server-setup-proxy.json', 'utf8'));
for (const key of ['PROXY_UPSTREAM_URL', 'PROXY_UPSTREAM_API_KEY', 'KNOWLEDGE_SERVICE_KEY']) {
  if (!process.env[key]) throw new Error(`缺少必需环境变量：${key}`);
}
config.upstream.url = process.env.PROXY_UPSTREAM_URL;
config.upstream.apiKey = process.env.PROXY_UPSTREAM_API_KEY;
config.tdai.apiKey = process.env.KNOWLEDGE_SERVICE_KEY;
config.skill.serviceToken = process.env.KNOWLEDGE_SERVICE_KEY;
config.knowledge.serviceToken = process.env.KNOWLEDGE_SERVICE_KEY;
fs.writeFileSync('/tmp/server-setup-proxy.json', JSON.stringify(config), { mode: 0o600 });
