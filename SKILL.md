---
name: reel-publisher
description: Publish a finished vertical video (MP4) as an Instagram Reel and a YouTube Short in one go, with a researched caption, trending hashtags, a Shorts title and a named original sound, then optionally delete the local files. Use for "post this reel", "upload to Instagram and YouTube", "publish my short", "auto-post my reels", or /reel-publisher. Works with any video tool's output.
---

# Reel Publisher

Takes one local MP4 (9:16, 3-90 s) and publishes it to **Instagram Reels** and **YouTube Shorts**.
Posting goes through the **Composio** MCP server (the user's own connected accounts). Because Instagram can
only fetch a video from a public URL, the file is first put in public storage (Vercel Blob by default).

## Rules (always)
- **Never publish without a clear "yes"** from the user in chat for that specific post: show the video path,
  the account(s), the caption, hashtags and YouTube title first. A yes for one post never covers the next.
- **Right account:** several Instagram/YouTube accounts may be connected. Ask which one once, then always pass
  that Composio account alias on every call. Never guess.
- **Secrets:** never print, open or paste tokens (`.env.local`, API keys). Never ask the user to paste one in chat.
- **Audio honesty:** the Instagram and YouTube APIs post the video's own audio. They cannot attach songs from the
  in-app trending-audio libraries, and copyrighted songs inside the file get muted or claimed. Say so if asked;
  offer to name the original sound (`audio_name`) or to hand the user the file so they can add a song in the app
  (see the `trending-audio` skill).
- **No growth promises:** hashtags help discovery; they don't guarantee reach.
- **Delete only after success:** local cleanup runs only after both posts are confirmed live, and only on the
  files this skill made or the user named.

## 0 · One-time setup (check, then guide)
1. **Tools:** `ffmpeg -version` and `node -v` (Node 18+). Missing: macOS `brew install ffmpeg node`,
   Windows `winget install Gyan.FFmpeg OpenJS.NodeJS.LTS`, Linux `sudo apt install ffmpeg nodejs` (the user runs sudo).
2. **Public storage (Vercel Blob, free tier):** `npm i -g vercel`, `vercel login` (the user signs in), then in a
   folder of its own (the "publish folder"):
   ```bash
   vercel link --yes --project reel-publisher
   vercel blob store add reels --region <nearest, e.g. bom1, iad1, fra1>   # answer Y to "link to project"
   vercel env pull .env.local --yes                                        # writes BLOB_READ_WRITE_TOKEN (private)
   ```
   Make sure `.env.local` is git-ignored. Other storage (Cloudflare R2, S3, your own server) also works,
   as long as the final link is a **direct HTTPS .mp4** with no redirects.
3. **Accounts (Composio MCP):** `COMPOSIO_SEARCH_TOOLS` for "upload a reel to Instagram" and "upload a video to
   YouTube"; if a toolkit has no active connection, `COMPOSIO_MANAGE_CONNECTIONS` (action `add`, an alias such as
   the brand name). Show the link; the user signs in. Then `action: list` to confirm it is ACTIVE.
   Instagram must be a **Business or Creator** account. On a phone, the link may open the Instagram app and
   fail: open it in Safari/Chrome (long-press → open in browser) or on a computer.

## 1 · Prepare the post
- **Video check:** `ffprobe` it: 9:16 (1080x1920 ideal), H.264 + AAC, 3-90 s (Shorts ≤ 3 min; keep ≤ 60 s for
  safety). `scripts/upload.sh` re-encodes to a post-ready copy anyway.
- **Caption:** in the video's language. Line 1 is the hook (a question or a bold claim), then one line of value,
  then a soft CTA ("Follow for more"). Add the user's @handle if they have one.
- **Hashtags:** research what is trending *now* for the topic and market (web search when available). Use
  3-5 niche tags + 1-2 broad ones (`#reels`, `#shorts`). No banned or irrelevant tags, no 30-tag walls.
- **YouTube:** title ≤ 100 chars ending with `#Shorts`; description = caption + a short disclaimer if it is
  finance/health advice; 5-10 tags; category (27 Education, 22 People & Blogs, 24 Entertainment, 28 Science & Tech).
- **Original sound name** (Instagram `audio_name`): "<Brand> · <topic>".
- **AI disclosure:** if the voice or visuals are AI-made, remind the user to tick the platforms' AI label
  (YouTube "altered or synthetic content"; Instagram "AI info").
Show all of it to the user and wait for **yes**.

## 2 · Upload to public storage
```bash
scripts/upload.sh <path/to/video.mp4> [<publish-folder>]
```
Prints one `https://…public.blob.vercel-storage.com/reels/<name>-<timestamp>.mp4` URL. Check it:
`curl -sI <url>` → `HTTP 200`, `content-type: video/mp4`, no `location:` header.

## 3 · Publish
**Instagram Reel** (Composio, `account: <alias>`):
1. `INSTAGRAM_GET_USER_INFO` once to get the numeric `ig_user_id` (store it for later).
2. `INSTAGRAM_POST_IG_USER_MEDIA` with `ig_user_id`, `media_type: "REELS"`, `video_url`, `caption` (plain `#`, not
   `%23`), `share_to_feed: true`, `thumb_offset` (ms of a good frame), optional `audio_name` → `creation_id`.
3. `INSTAGRAM_POST_IG_USER_MEDIA_PUBLISH` with `ig_user_id`, `creation_id`, `max_wait_seconds: 240`.
4. `INSTAGRAM_GET_IG_MEDIA` (fields `caption,permalink`) → check the caption rendered, give the permalink.
A container in ERROR state can't be re-used: fix the input and create a new one.

**YouTube Short** (the upload tool takes a Composio file key, not a URL), in `COMPOSIO_REMOTE_WORKBENCH`:
```python
import requests
p = "/home/user/short.mp4"
open(p, "wb").write(requests.get(VIDEO_URL, timeout=120).content)
up, err = upload_local_file(p)
res, e = run_composio_tool("YOUTUBE_UPLOAD_VIDEO", {
  "title": TITLE, "description": DESCRIPTION, "tags": TAGS, "categoryId": "27", "privacyStatus": "public",
  "videoFilePath": {"name": "short.mp4", "mimetype": "video/mp4", "s3key": up["s3key"]}}, account=ALIAS)
```
The link is `https://youtube.com/shorts/<id>`. `quotaExceeded` (403) means the daily YouTube API quota is used up
(it resets at midnight Pacific); tell the user, post Instagram now and YouTube later.

## 4 · Clean up (only after both are live)
```bash
scripts/cleanup.sh <path/to/video.mp4> [more files…]
```
Deletes the named video(s) and the `-post.mp4` copy made by `upload.sh`. The public copy stays in storage as the
backup (delete it there with `vercel blob del <url>` if the user wants). Report the links and the space freed.

## Troubleshooting
| problem | fix |
|---|---|
| Instagram 400 "unsupported post request" | wrong `ig_user_id` or a personal (not Business/Creator) account |
| Instagram can't fetch the video | the URL redirects or isn't public: check with `curl -sI` |
| `No Vercel Blob token found` | run `vercel env pull .env.local --yes` in the publish folder |
| YouTube `quotaExceeded` | wait for the daily reset (midnight Pacific) |
| connect link says "profile doesn't exist" on a phone | it opened in the Instagram app: open the link in a browser instead |
| disk full during upload | free space; the script needs ~2x the video size temporarily |

_MIT licensed. Independent of any paid video tool; it publishes videos you are allowed to post._
