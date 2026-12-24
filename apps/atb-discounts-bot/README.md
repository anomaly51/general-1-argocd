# ATB discounts bot production

Checks the ATB product pages from a shopping list once a day and sends a picture to one Telegram
group when a discount appears, changes or ends. Argo Application `apps-atb-discounts-bot`, namespace
`apps`, policy `prod-only`. Source: `anomaly51/atb-discounts-bot` (private). No route, no inbound traffic.

## Vault

```sh
vault policy write atb-discounts-bot apps/atb-discounts-bot/runtime-policy.hcl
vault write auth/kubernetes/role/atb-discounts-bot @apps/atb-discounts-bot/runtime-role.json
vault policy write gitops-atb-discounts-bot apps/atb-discounts-bot/ci-policy.hcl
vault write auth/github/role/gitops-atb-discounts-bot @apps/atb-discounts-bot/ci-role.json
```

`kv/apps/atb-discounts-bot` holds `BOT_TOKEN`, `TELEGRAM_CHAT_ID` and `SHEET_ID`. The IDs are not
credentials, but this repository is public, so keep them out of values.

## First deployment

1. Create the Vault policies, roles and secret above.
2. Merge with a merge commit: `_release.revision` pins the chart commit, so squash and rebase break it.
3. Push a commit to `main` of the source repository. Until CI records the image digest, the pod waits
   in `ImagePullBackOff`.
4. Check the log for `Checked N of N products` and that the Application is Synced and Healthy.
5. Commit `bot.sendEnabled: true`. While it is false, changes are only logged and stay pending.

The state PVC has `Delete=false,Prune=false`.
