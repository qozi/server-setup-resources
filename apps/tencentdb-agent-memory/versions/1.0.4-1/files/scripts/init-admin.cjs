/**
 * 在一次性容器内初始化并验证管理员；随机 key 与数据库必须成套保留。
 * 先以独占方式保存 key，再调用 API，避免请求成功但响应丢失时无法恢复凭据。
 */
const fs = require('node:fs');
const crypto = require('node:crypto');

/**
 * 创建或复用管理员并验证保存的 key，失败时拒绝继续启动上层服务。
 * @returns {Promise<void>} 初始化成功后完成。
 * @throws {Error} API 异常、key 不匹配或持久化失败时抛出。
 */
async function main() {
  const keyFile = '/data/admin/.admin-key';
  let key;
  try {
    key = fs.readFileSync(keyFile, 'utf8').trim();
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
    key = `sk-mem-${crypto.randomBytes(24).toString('hex')}`;
    fs.writeFileSync(keyFile, `${key}\n`, { mode: 0o600, flag: 'wx' });
  }
  if (!key) throw new Error('管理员 key 文件为空，请从备份恢复，不要删除数据库');
  fs.chmodSync(keyFile, 0o600);
  const headers = { 'Content-Type': 'application/json', 'x-tdai-service-id': 'default' };
  const init = await fetch('http://memory-core:8420/v3/internal/meta/user/init-admin', {
    method: 'POST', headers,
    body: JSON.stringify({ username: process.env.MEMORY_CORE_ADMIN_USERNAME || 'admin', user_key: key }),
    signal: AbortSignal.timeout(15000),
  });
  if (init.status !== 200 && init.status !== 409) {
    throw new Error(`管理员初始化失败，HTTP ${init.status}`);
  }
  const verify = await fetch('http://memory-core:8420/v3/meta/auth/verify', {
    method: 'POST', headers, body: JSON.stringify({ user_key: key }),
    signal: AbortSignal.timeout(15000),
  });
  if (!verify.ok) throw new Error(`管理员校验失败，HTTP ${verify.status}`);
  const body = await verify.json();
  if (body.code !== 0 || body.data?.valid !== true || !body.data?.user?.user_id) {
    throw new Error('管理员 key 与数据库不匹配，请恢复同一份完整备份');
  }
  console.log('管理员初始化及校验完成；登录 key 位于 storage/admin/.admin-key，请在服务器上安全查看。');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
