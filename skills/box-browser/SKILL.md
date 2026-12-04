---
name: box-browser
description: Use the yolobox's own browser — a real Chromium the user can watch and take over through noVNC. Use when a task needs a browser (open a page, fill a form, click through a flow, check console errors, network traffic or page speed, compare how something looks), and whenever you are about to use the Playwright or Chrome DevTools browser tools in this box.
---

# The box's browser

This box has a real Chromium on a virtual screen. You drive it through two sets of MCP tools, and the
user can watch it live and take over with their mouse and keyboard.

- **Playwright tools** (`browser_navigate`, `browser_click`, `browser_type`, `browser_snapshot`, …) —
  flows and forms: open pages, click, type, read the page.
- **Chrome DevTools tools** (`navigate_page`, `list_console_messages`, `list_network_requests`,
  `performance_start_trace`, `emulate`, `lighthouse_audit`, …) — console errors, network traffic, performance traces and audits, slow network or
  CPU emulation.

Both act on the **same** browser window.

## Starting and watching

The browser starts by itself on your first browser tool call (it takes a few seconds).

The first time in a session that you are about to use the browser, **before any browser tool call**, tell
the user how to watch and **end your turn**, so they have time to connect:

> To watch the browser, connect with `ssh -p <the box's SSH port> -L 6080:localhost:6080 yolo@<the box's host>`
> and open http://localhost:6080/vnc.html?autoconnect=true&resize=scale — tell me when you're watching
> (or say "go" if you don't need to).

Continue when they answer. Skip this only when they have already said they don't need to watch, or they
are already watching. Writing the instructions and carrying on in the same turn does not count: the user
cannot connect while you work. You can also run `browser-start` yourself in the shell; it prints the same
instructions.

## Working with the user

- If the user says they are taking over (to log in, to fix an input, to look at something), stop using
  the browser tools until they say you can continue. Do not fight them for the mouse.
- Logins and cookies persist in the browser profile (`/workspace/.home/browser-profile`) across restarts.
  Never type passwords or other secrets yourself; ask the user to type them in the noVNC view.
- When you are done with the browser and the session will go on without it, run `browser-stop` to free
  its memory (about 0.5 GB).

## When it does not work

- Browser tools fail to connect: run `browser-start` in the shell and read its message.
- `browser-start` says the browser stack is not installed: the box was built without
  `INSTALL_BROWSER=true`; tell the user.
