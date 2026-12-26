# Mistral plan and spend for Omarchy

> **Fork — `dthuerck.mistral-plan`.** This copy of
> [jeesondk/omarchy-mistral-plan](https://github.com/jeesondk/omarchy-mistral-plan)
> adds the plan's **weekly window** as its own row next to the Vibe month
> pool's **Monthly** row, and gives the panel's single **balance slot to the
> API pool**, so the money row shows the API credit (~€12.74/month) instead of
> the Vibe allowance. Keeping the API pool out of the limit rows also makes
> the Weekly and Monthly meters identical plain bars (upstream's flat meters,
> and an earlier fork revision's scoped API tick, rendered differently).
> It also fixes the panel's **local session stats**: Omarchy's collector
> attributes a session only when its model alias resolves through
> `config.toml`, so sessions on models a minimal config never declares
> (mistral-5-0-flash) counted for no one. The fork runs the same collector
> against a shadow Vibe home — real logs by symlink, plus a config declaring
> the Mistral-published models from Vibe's own cached model catalog — and
> merges the corrected stats into its patch. Your real `~/.vibe/config.toml`
> is never touched. It keeps its own state in
> `~/.local/state/omarchy/mistral-plan-fork/`. Only one of the two plugins
> should be enabled at a time: both patch the same `vibe.json` record.
>
> **Known limitation:** the balance row's *title* ("Balance") is hardcoded in
> the Omarchy agents panel itself (`I18n.t("agents.balance")`), so the record
> cannot rename it to "API credit" — only the value it shows can be changed.
>
> The plan label follows Omarchy's own collector mapping: the chat plan Mistral
> internally calls `INDIVIDUAL` is shown as **Pro**, not "Individual".

## Panel clone (dthuerck.agents)

The record cannot rename the balance row or add a hover tooltip — both live in
the panel's QML. Those two are patched in a clone of the built-in panel:

- `omarchy plugin clone omarchy.agents` → `~/.config/omarchy/plugins/dthuerck.agents`
  (the shell routes the Super+Ctrl+X binding to the clone via `clonedFrom`)
- `agents-panel.patch` renames the row to **API credit** and adds a hover
  tooltip showing the EUR usage ("€X of €Y API credit used"); the fork writes
  `balance.spent` at 6-decimal precision so tiny usages stay visible
- `apply-panel-clone.sh` re-applies everything after a re-clone, including the
  cross-plugin imports (`../panels/elsewhen/Model.js`, `../panels/tailscale`)
  that `omarchy plugin clone` does not copy and without which the clone fails
  to load

**Trade-off:** the cloned panel is frozen at today's upstream version — panel
updates arrive only by re-cloning and re-running `apply-panel-clone.sh`.

An [Omarchy](https://omarchy.org) shell plugin that adds your Mistral plan, Vibe
budget and API budget to the Agents panel, next to Claude Code, OpenRouter and
the rest. Omarchy's built-in Mistral Vibe section only shows local stats.

![The Mistral Vibe section of the Agents panel with the plan, Vibe and API budgets, and the balance](preview.png)

These are example numbers: a Team plan with pay-as-you-go on, 40% of a €300
Vibe budget used and the API budget untouched.

## Install

You need Omarchy with the Agents panel, and Mistral Vibe installed with `uv tool`
(or Mistral's installer, which uses it) and signed in, by browser or API key.
The plugin's helpers run with `python3`, which Omarchy includes.
Without a usable Vibe or sign-in, the plugin falls back to an API key in
`MISTRAL_API_KEY` or `~/.vibe/.env`.

```bash
omarchy plugin add https://github.com/jeesondk/omarchy-mistral-plan.git --enable
```

If nothing appears, run `omarchy restart shell`. To turn it off:

```bash
omarchy plugin disable io.github.jeesondk.mistral-plan
```

The panel's next refresh removes everything the plugin added.

## Remove

```bash
omarchy plugin remove io.github.jeesondk.mistral-plan
rm -rf ~/.local/state/omarchy/mistral-plan
```

The second line deletes the last figures the plugin saved. Nothing else is
left behind: Vibe's own files and sign-in are Vibe's, and the Agents panel
drops the plugin's figures at its next refresh.

## What it reads

- **Network:** every 15 minutes, or 5 minutes after a failed check, it calls
  `GET /v1/billing/budget` and `GET /v1/billing/subscription` on `api.mistral.ai`.
  These are the calls Vibe uses for its footer.
- **Sign-in:** `vibe-billing.py` runs in Vibe's own Python and uses Vibe's code to
  make those calls, so Vibe reads and renews its own sign-in in the system keyring.
  The plugin itself never sees those tokens.
- **Files:** it writes the result to
  `~/.local/state/omarchy/mistral-plan/budget.json` and adds it to the panel's
  `vibe.json` record. It may read `~/.vibe/.env`. Vibe's code can
  update its own files in `~/.vibe`, as it does when you start Vibe.

## What it can't show

- **Pay-as-you-go spend or credit balance.** The API only says whether PAYG is on,
  so `PAYG` in the header doesn't mean anything has been charged. Check the
  [Admin Panel](https://admin.mistral.ai/organization/usage) for those.
- **Spend past the included budget.** Mistral documents usage as 0-100%, so the
  balance line is expected to stop at the full budget while PAYG keeps charging.
- **Your overage spending cap.** The API doesn't report it.

"Spent" is the reported percentage times the budget, which is your use of the
included allowance, not an invoice.

## Limitations

- It uses Vibe's internal modules, so a Vibe update can break it. It then falls back
  to an API key, if there is one. Tested with Vibe 3.2.3.
- Only tested on one Team plan. Other plans may answer differently.
- Mistral's billing API is tagged beta and could change.
- `/v1/billing/budget` needs the `see_org_inference_usage` permission. Without it,
  or if the sign-in is refused, the plugin removes its figures.
- It re-applies its figures each time Omarchy's collector rewrites the record, so
  they're missing for a few milliseconds on each panel refresh.
- After editing `Service.qml`, run `omarchy restart shell` to load the new code.

## Goes well with

[omarchy-vibe](https://github.com/jeesondk/omarchy-vibe), which gives Mistral
Vibe what Omarchy gives Claude Code and Codex: an app launcher with an icon in
your theme, Install and Remove menu entries, the shared `~/.agents/AGENTS.md`
rules, and a terminal button and Make icons on the Vibe section this plugin
fills in. It's an installer rather than a plugin, because those live outside
the shell; its README has the steps.

## Tests

```bash
python3 -I -B test/test_refresh_budget.py
```

Not affiliated with Mistral AI or Omarchy.
