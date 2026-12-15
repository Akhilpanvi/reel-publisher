# reel-publisher

An open-source skill for Claude Code (and other agents that read `SKILL.md`) that publishes a finished vertical
video as an **Instagram Reel** and a **YouTube Short** in one step:

- researches **trending hashtags**, writes the caption and a `#Shorts` title, and names your original sound
- puts the video in **public storage** (Vercel Blob, free tier), so Instagram can fetch it
- posts to both platforms through **Composio** with your own connected accounts
- **asks before every post**, gives you the links, then deletes the local files to save space

It works with any video tool's output (CapCut, Premiere, Remotion, ffmpeg, AI video tools…).

## Install
```bash
git clone https://github.com/Akhilpanvi/reel-publisher ~/.claude/skills/reel-publisher
chmod +x ~/.claude/skills/reel-publisher/scripts/*.sh
```
Then in Claude Code: *"post videos/my-reel.mp4 to Instagram and YouTube"* or `/reel-publisher`.
The first run walks you through setup.

## You need
- `ffmpeg` and Node.js 18+
- a free [Vercel](https://vercel.com) account (Blob storage) and the `vercel` CLI, or any storage that gives a
  direct public `.mp4` link
- the [Composio](https://composio.dev) MCP server connected to Claude, with **Instagram (Business or Creator)**
  and **YouTube** connected

## What it can't do (platform limits)
- **Trending songs:** the Instagram and YouTube APIs post the video's own audio. They can't attach songs from the
  in-app music libraries, and copyrighted songs inside the file get muted or claimed. To use a trending song,
  use [trending-audio](https://github.com/Akhilpanvi/trending-audio): it picks the song and hands the reel to you
  ready to post from the app in about 30 seconds.
- **Guaranteed reach:** hashtags help discovery. Growth mostly comes from the hook, consistency and replies.
- **YouTube quota:** the YouTube API has a daily quota; when it runs out, YouTube posts wait until the next day.

## Files
```
SKILL.md            the workflow the agent follows
scripts/upload.sh   post-ready copy + upload to Vercel Blob → prints the public URL
scripts/cleanup.sh  deletes local videos after both posts are live
```

## Safety
- Never posts without your explicit "yes" for that post.
- Never prints or asks for tokens; the Blob token stays in your git-ignored `.env.local`.
- Only post videos you have the rights to.

## License
MIT. See `LICENSE`.
