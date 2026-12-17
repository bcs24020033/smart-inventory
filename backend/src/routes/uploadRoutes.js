import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { DomainError } from '../domain/quantityMath.js';
import { generateId } from '../security/crypto.js';
import {
  resolveWorkspaceContext,
  withAuthorizedWorkspace,
  recordAudit,
} from '../security/rbac.js';

const MAX_UPLOAD_BYTES = 5 * 1024 * 1024; // 5 MB
const SIGNED_URL_TTL_SECONDS = 60 * 60 * 24; // 24 hours

function signUploadToken(secret, fileId, workspaceId, exp) {
  return crypto
    .createHmac('sha256', secret)
    .update(`upload:${fileId}:${workspaceId}:${exp}`)
    .digest('hex');
}

function verifyUploadSignature(secret, fileId, workspaceId, expStr, sigHex) {
  const exp = Number(expStr);
  if (!workspaceId || !Number.isFinite(exp) || exp <= Math.floor(Date.now() / 1000)) {
    return false;
  }
  if (typeof sigHex !== 'string' || !/^[0-9a-f]{64}$/i.test(sigHex)) {
    return false;
  }
  const expected = signUploadToken(secret, fileId, workspaceId, exp);
  return crypto.timingSafeEqual(Buffer.from(sigHex.toLowerCase(), 'utf8'), Buffer.from(expected, 'utf8'));
}

function detectImageType(buf) {
  if (!Buffer.isBuffer(buf) || buf.length < 12) return null;
  // JPEG: FF D8 FF
  if (buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) {
    return { mime: 'image/jpeg', ext: 'jpg' };
  }
  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47 &&
    buf[4] === 0x0d && buf[5] === 0x0a && buf[6] === 0x1a && buf[7] === 0x0a
  ) {
    return { mime: 'image/png', ext: 'png' };
  }
  // WEBP: RIFF....WEBP
  if (
    buf.subarray(0, 4).toString('ascii') === 'RIFF' &&
    buf.subarray(8, 12).toString('ascii') === 'WEBP'
  ) {
    return { mime: 'image/webp', ext: 'webp' };
  }
  return null;
}

export function registerUploadRoutes(app, { db, env }) {
  fs.mkdirSync(env.uploadDir, { recursive: true });

  app.post('/api/v1/uploads/images', async (request, reply) => {
    const ctx = await resolveWorkspaceContext(request, db, env, { requireActive: true, permission: 'upload:write' });

    let buffer;
    let originalName = 'upload.img';

    if (request.isMultipart && request.isMultipart()) {
      const part = await request.file({ limits: { fileSize: MAX_UPLOAD_BYTES } });
      if (!part) {
        throw new DomainError(400, 'MISSING_FILE', 'No file uploaded.');
      }
      originalName = path.basename(part.filename || 'upload.img');
      buffer = await part.toBuffer();
    } else if (request.body && typeof request.body.base64 === 'string') {
      buffer = Buffer.from(request.body.base64, 'base64');
      originalName = path.basename(String(request.body.filename || 'upload.img'));
    } else {
      throw new DomainError(400, 'INVALID_UPLOAD', 'Expected multipart file or JSON { base64, filename }.');
    }

    if (buffer.length === 0 || buffer.length > MAX_UPLOAD_BYTES) {
      throw new DomainError(413, 'FILE_TOO_LARGE', 'File must be between 1 byte and 5 MB.');
    }

    const detected = detectImageType(buffer);
    if (!detected) {
      throw new DomainError(
        415,
        'UNSUPPORTED_MEDIA_TYPE',
        'Only valid JPEG, PNG, or WEBP image files (verified by magic bytes) are accepted.',
      );
    }

    const id = generateId('img');
    const storageFilename = `${id}.${detected.ext}`;
    const fullPath = path.join(env.uploadDir, storageFilename);
    fs.writeFileSync(fullPath, buffer);

    const now = new Date().toISOString();
    try {
      await db.withWorkspaceContext(
        {
          workspaceId: ctx.workspace.id,
          userId: ctx.user.id,
          asAppRole: Boolean(env.dbUseAppRole),
        },
        async (tx) => {
          await tx.execute(`
            INSERT INTO uploaded_files (id, workspace_id, uploaded_by_user_id, mime_type, byte_size, storage_filename, original_name, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
          `, [id, ctx.workspace.id, ctx.user.id, detected.mime, buffer.length, storageFilename, originalName, now]);

          await recordAudit(tx, {
            workspaceId: ctx.workspace.id,
            actorUserId: ctx.user.id,
            actorRole: ctx.role,
            action: 'IMAGE_UPLOADED',
            entityType: 'uploaded_file',
            entityId: id,
            summary: `Uploaded ${detected.mime} (${buffer.length} bytes).`,
          });
        },
      );
    } catch (err) {
      try {
        fs.unlinkSync(fullPath);
      } catch {
        // ignore cleanup error
      }
      throw err;
    }

    const exp = Math.floor(Date.now() / 1000) + SIGNED_URL_TTL_SECONDS;
    const sig = signUploadToken(env.jwtSecret, id, ctx.workspace.id, exp);

    return reply.code(201).send({
      file: {
        id,
        url: `/api/v1/uploads/${id}?ws=${encodeURIComponent(ctx.workspace.id)}&exp=${exp}&sig=${sig}`,
        authenticatedUrl: `/api/v1/uploads/${id}`,
        mimeType: detected.mime,
        byteSize: buffer.length,
        expiresAt: new Date(exp * 1000).toISOString(),
      },
    });
  });

  app.get('/api/v1/uploads/:fileId', async (request, reply) => {
    let meta;
    if (request.headers.authorization) {
      // Authenticated Bearer path: strictly RLS-scoped via withAuthorizedWorkspace.
      meta = await withAuthorizedWorkspace(
        request,
        db,
        env,
        { requireActive: false },
        async (ctx, tx) =>
          await tx.queryOne(
            'SELECT * FROM uploaded_files WHERE id = ? AND workspace_id = ?',
            [request.params.fileId, ctx.workspace.id],
          ),
      );
    } else {
      // Non-user HMAC-signed URL path (used by <img> / Flutter Image.network where no user JWT is attached):
      // strictly validates HMAC signature over (fileId, workspaceId, exp) and workspace non-DELETED status.
      const ws = String(request.query?.ws || '').trim();
      const exp = String(request.query?.exp || '').trim();
      const sig = String(request.query?.sig || '').trim();
      if (!verifyUploadSignature(env.jwtSecret, request.params.fileId, ws, exp, sig)) {
        throw new DomainError(401, 'UNAUTHORIZED', 'Missing Bearer token or invalid/expired signed image token.');
      }
      const workspace = await db.queryOne('SELECT id, status FROM workspaces WHERE id = ?', [ws]);
      if (!workspace || workspace.status === 'DELETED') {
        throw new DomainError(410, 'WORKSPACE_DELETED', 'Workspace is unavailable.');
      }
      meta = await db.queryOne(
        'SELECT * FROM uploaded_files WHERE id = ? AND workspace_id = ?',
        [request.params.fileId, workspace.id],
      );
    }

    if (!meta) {
      throw new DomainError(404, 'FILE_NOT_FOUND', 'File not found in this workspace.');
    }
    const fullPath = path.join(env.uploadDir, path.basename(meta.storage_filename));
    if (!fs.existsSync(fullPath)) {
      throw new DomainError(404, 'FILE_MISSING', 'Stored file bytes are unavailable.');
    }
    return reply
      .header('Content-Type', meta.mime_type)
      .header('X-Content-Type-Options', 'nosniff')
      .header('Cache-Control', 'private, max-age=3600')
      .send(fs.readFileSync(fullPath));
  });
}
