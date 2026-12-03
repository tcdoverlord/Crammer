import http from "node:http";
import { pipeline } from "node:stream/promises";
import {
  S3Client,
  GetObjectCommand,
  HeadObjectCommand,
  HeadBucketCommand
} from "@aws-sdk/client-s3";

const bucket = process.env.AWS_S3_BUCKET_NAME;

const s3 = new S3Client({
  endpoint: process.env.AWS_ENDPOINT_URL,
  region: process.env.AWS_DEFAULT_REGION || "auto",
  forcePathStyle: true,
  credentials: {
    accessKeyId: process.env.AWS_ACCESS_KEY_ID,
    secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY
  }
});

const types = {
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".png": "image/png",
  ".webp": "image/webp",
  ".gif": "image/gif",
  ".avif": "image/avif"
};

const server = http.createServer(async (req, res) => {
  res.setHeader("X-Content-Type-Options", "nosniff");

  try {
    if (!["GET", "HEAD"].includes(req.method)) {
      return res.writeHead(405).end();
    }

    if (req.url === "/health") {
      return res.writeHead(200).end("OK");
    }

    if (req.url === "/ready") {
      await s3.send(new HeadBucketCommand({
        Bucket: bucket
      }), { abortSignal: AbortSignal.timeout(10000) });

      return res.writeHead(200).end("OK");
    }

    const key = decodeURIComponent(req.url.slice(1));

    if (
      !/^catalog\/[A-Za-z0-9_-][A-Za-z0-9_. -]{0,240}$/.test(key) ||
      key.includes("..")
    ) {
      return res.writeHead(404).end();
    }

    const ext = key.slice(key.lastIndexOf(".")).toLowerCase();

    if (!Object.hasOwn(types, ext)) {
      return res.writeHead(404).end();
    }

    const params = { Bucket: bucket, Key: key };

    const result = await s3.send(
      req.method === "HEAD"
        ? new HeadObjectCommand(params)
        : new GetObjectCommand(params),
      { abortSignal: AbortSignal.timeout(10000) }
    );

    res.setHeader("Content-Type", types[ext]);
    res.setHeader("Cache-Control", "public, max-age=300");

    if (result.ContentLength !== undefined) {
      res.setHeader("Content-Length", result.ContentLength);
    }

    res.writeHead(200);

    if (req.method === "HEAD") {
      return res.end();
    }

    await pipeline(result.Body, res);

  } catch (error) {
    if (res.headersSent) {
      return res.destroy();
    }

    const status = error.$metadata?.httpStatusCode;

    res.writeHead(
      req.url === "/ready" ? 503 :
      status === 404 || status === 403 ? 404 : 502
    ).end("Media unavailable");
  }
});

server.requestTimeout = 15000;
server.headersTimeout = 10000;

const port = Number(process.env.PORT || 8080);

server.listen(port, "0.0.0.0", () => {
  console.log("Crammer Media-Proxy listening on " + port);
});
