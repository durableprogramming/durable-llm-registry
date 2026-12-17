# Kunavo API Catalog

This catalog covers chat models only. Use a chat ID from `GET /v1/models` with `POST /v1/chat/completions`. Check `kunavo.endpoint` before sending a request. The list also includes media models.

The [API subset](openapi.yaml) documents authentication, chat and model discovery. The [JSON Lines catalog](models.jsonl) includes capabilities, cache prices and long-context tiers. Rates are USD per million tokens. If the input exceeds a listed threshold, the higher tier applies to the whole request.

| Model ID | Context | Output limit | Standard input | Standard output | Long-context threshold |
| --- | ---: | ---: | ---: | ---: | ---: |
| `claude-fable-5` | 1000000 | 128000 | 7 | 35 | — |
| `claude-fable-5-1` | 1000000 | 128000 | 7 | 35 | — |
| `claude-fable-5-2` | 1000000 | 128000 | 5.6 | 28 | — |
| `claude-haiku-4-5` | 200000 | 64000 | 0.7 | 3.5 | — |
| `claude-haiku-5-5` | 1000000 | 128000 | 0.07 | 0.35 | 100000 |
| `claude-opus-4-6` | 1000000 | 128000 | 3.5 | 17.5 | — |
| `claude-opus-4-7` | 1000000 | 128000 | 3.5 | 17.5 | — |
| `claude-opus-4-8` | 1000000 | 128000 | 3.5 | 17.5 | — |
| `claude-opus-5` | 1000000 | 128000 | 3.5 | 17.5 | — |
| `claude-opus-5-5` | 1000000 | 128000 | 2.8 | 14 | — |
| `claude-sonnet-4-6` | 1000000 | 128000 | 2.1 | 10.5 | — |
| `claude-sonnet-5` | 1000000 | 128000 | 1.4 | 7 | — |
| `claude-sonnet-5-5` | 1000000 | 128000 | 1.4 | 7 | — |
| `gpt-5-5` | 1050000 | 128000 | 2 | 12 | 272000 |
| `gpt-5-6-sol` | 1050000 | 128000 | 2 | 12 | 272000 |
| `gpt-5-6-terra` | 1050000 | 128000 | 0.7 | 4.2 | 272000 |
| `gpt-6-astra` | 1050000 | 128000 | 4 | 20 | 272000 |
| `gpt-6-luna` | 1050000 | 128000 | 0.04 | 0.2 | 272000 |
| `gpt-6-sol` | 1050000 | 128000 | 0.8 | 4 | 272000 |
| `gpt-6-1-sol` | 1050000 | 128000 | 0.8 | 4 | 272000 |
| `gpt-6-1-terra` | 1050000 | 128000 | 0.4 | 2 | 272000 |
| `gpt-6-2-astra` | 1050000 | 128000 | 3.2 | 16 | 272000 |
| `gpt-6-2-sol` | 1050000 | 128000 | 0.8 | 4 | 272000 |
