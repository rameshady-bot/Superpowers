# Free LLM APIs reference

Read this file only when the user asks which free LLM API to use, needs a base URL or key page, or wants a prompt adapted to a free model's limits.

**Snapshot:** compiled 2026-11-03 from [open-free-llm-api/awesome-freellm-apis](https://github.com/open-free-llm-api/awesome-freellm-apis) (page dated 2026-10-20, refreshed from freellm.net). Trial-credit and data-training notes come from [cheahjs/free-llm-api-resources](https://github.com/lloydchang/cheahjs-free-llm-api-resources) (mirror, undated, 2024-era content).

Free tiers change often. Treat every limit below as provisional and check the provider's console before building on it. Never send confidential or client data to a free tier: several providers use free-tier traffic for training.

## Permanent free tiers

Base URLs are OpenAI-compatible unless the provider uses its own API (Gemini, Cloudflare, Cohere, Ollama, Z AI).

| Provider | API key page | Base URL | Stated free limits | Signup | Notable models |
|---|---|---|---|---|---|
| Google Gemini | aistudio.google.com/app/apikey | https://generativelanguage.googleapis.com/v1beta | Gemini 3.6 Flash: 15 RPM, 1,500 RPD; limits set per project | No card | gemini-3.8-flash, gemini-3.7-flash, gemini-3.6-flash |
| Groq | console.groq.com/keys | https://api.groq.com/openai/v1 | 30 RPM; daily cap varies by model (250 to 14,400 RPD) | No card | moonshotai/kimi-k2-instruct, groq/compound |
| Cerebras | cloud.cerebras.ai | https://api.cerebras.ai/v1 | zai-glm-4.7: 10 RPM, 100 RPD, 1M TPD | No card | zai-glm-4.7, llama3.1-70b |
| Mistral AI | console.mistral.ai/api-keys | https://api.mistral.ai/v1 | Mistral Medium 3.5: ~1 RPS, 500K TPM | See note 1 | mistral-medium-3-5-128b, open-mistral-7b, open-mixtral-8x7b |
| NVIDIA NIM | build.nvidia.com/settings/api-keys | https://integrate.api.nvidia.com/v1 | Up to 40 RPM | Phone verification | z-ai/glm-5.2, z-ai/glm-5.1 |
| Cohere | dashboard.cohere.com/api-keys | https://api.cohere.com/v2 | 20 RPM | No card | command-a, command-r |
| Cloudflare Workers AI | dash.cloudflare.com/profile/api-tokens | https://api.cloudflare.com/client/v4/accounts/{account_id}/ai/run | 10K neurons/day (shared) | No card | @cf/meta/llama-3.3-70b-instruct-fp8-fast |
| Hugging Face | huggingface.co/settings/tokens | https://router.huggingface.co/v1 | Credit-metered | No card | meta-llama-3-1-8b-instruct, google/gemma-3-4b-it, phi-4 |
| SambaNova | cloud.sambanova.ai/apis | https://api.sambanova.ai/v1 | 20 RPM, 20 RPD, 200K TPD | Registration | DeepSeek-V3.1, DeepSeek-V3.2, MiniMax-M2.7 |
| SiliconFlow | cloud.siliconflow.cn/account/ak | https://api.siliconflow.cn/v1 | Qwen3-8B: 1,000 RPM, 50K TPM | Registration | Qwen/Qwen3-8B, DeepSeek-R1-Distill-Qwen-7B |
| ModelScope | modelscope.cn/my/myaccesstoken | https://api-inference.modelscope.cn/v1 | 2,000 RPD total | Registration | MiniMax-M2.5, Qwen3.5-35B-A3B |
| Alibaba Model Studio | bailian.console.alibabacloud.com | https://dashscope-intl.aliyuncs.com/compatible-mode/v1 | Tiered by region | Registration | qwen3-max, qwen3-plus, qwen3-vl-plus |
| Z AI (Zhipu) | open.bigmodel.cn/usercenter/apikeys | https://open.bigmodel.cn/api/paas/v4 | 1 concurrent request | No card | GLM-4.7-Flash, GLM-4.6V-Flash |
| DeepSeek | platform.deepseek.com/api_keys | https://api.deepseek.com/v1 | Dynamic | Registration | deepseek-chat, deepseek-reasoner |
| xAI | console.x.ai | https://api.x.ai/v1 | Credit-based | Registration | grok-4.3, grok-4.1-fast, grok-3-mini |
| AI21 Labs | studio.ai21.com/account/api-key | https://api.ai21.com/studio/v1 | 200 RPM, 10 RPS | Registration | jamba-large-1-7, jamba-mini-2 |
| OVHcloud AI Endpoints | ovhcloud.com (AI Endpoints catalog) | https://oai.endpoints.kepler.ai.cloud.ovh.net/v1 | 2 RPM anonymous | Registration | qwen3.5-397b-a17b, meta-llama-3_3-70b-instruct |
| Ollama Cloud | ollama.com/settings/keys | https://ollama.com/api | Session and weekly limits | Registration | deepseek-v4-pro, deepseek-v4-flash, minimax-m3 |
| LLM7.io | token.llm7.io | https://api.llm7.io/v1 | 60 RPM, 250 req/hour | No card | gpt-oss:20b, mistral-nemo |
| Kilo Code | app.kilo.ai/profile | https://api.kilo.ai/api/gateway | 200 req/hour | No card | nemotron-3-ultra-550b:free, step-3.7-flash:free |
| OpenCode Zen | opencode.ai/auth | https://opencode.ai/zen/v1 | Not stated | Registration | deepseek-v4-flash-free, mimo-v2.5-free |
| Aion Labs | aionlabs.ai/app/api-keys | https://api.aionlabs.ai/v1 | 15 RPM, 20K TPD | Registration | aion-2.0, aion-3.0 |
| Agnes AI | platform.agnes-ai.com/settings/apiKeys | https://apihub.agnes-ai.com/v1 | 30 RPM | Registration | agnes-2.0-flash |
| Nebius | studio.nebius.com/settings/api-keys | https://api.studio.nebius.com/v1 | Tier-based | Registration | qwen3-235b-a22b |
| Nscale | console.nscale.com | https://inference.api.nscale.com/v1 | Fair-use | Registration | llama-3-3-70b-instruct |
| Chutes.ai | chutes.ai | https://api.chutes.ai/v1 | Community-powered | Registration | DeepSeek-R1 |
| Glhf.chat | glhf.chat | https://glhf.chat/api/openai/v1 | Free models unlimited (stated) | Registration | Llama-3.1-70B-Instruct |

## Aggregator with renewable free access

| Provider | API key page | Base URL | Stated free limits | Notes |
|---|---|---|---|---|
| OpenRouter | openrouter.ai/workspaces/default/keys | https://openrouter.ai/api/v1 | `:free` models: 20 RPM, 50 RPD; 1,000 RPD after a one-time $10 top-up | One key reaches many free models (suffix `:free`) |

## Trial credits (historical, verify before use)

Source content dates from 2024. Amounts may no longer apply.

| Provider | Credit | Condition |
|---|---|---|
| Baseten | $30 | Billed by compute time |
| NLP Cloud | $15 | Phone verification |
| Hyperbolic | $10 | |
| Upstage | $10 for 3 months | |
| Unify | $10 | Router to other providers |
| DeepInfra | $1.80 | |
| Together | $1 | |
| Fireworks | $1 | |

## Notes and source conflicts

1. **Mistral**: the current list says no card required. The older list says the free Experiment plan requires phone verification and opting into data training.
2. **Google AI Studio**: the older list says free-tier data is used for training outside the UK, Switzerland and EEA/EU.
3. **Data training**: the current list gives no training terms for any provider. Assume free-tier prompts may be logged or used unless the provider's terms say otherwise.
4. **NVIDIA NIM, AI21**: listed as permanent free in the current list, as trial credits in the older one.
5. **Cerebras**: the older list mentions a waitlist and an 8K context cap on the free tier; the current list does not.
6. **Groq**: daily caps differ by model; check the console's limits page.

## Using this with prompt-master

- Free tiers impose low RPM/RPD: write one complete prompt instead of iterating (this skill's core rule).
- Small free models (7B to 30B) need explicit output format, short context and few-shot examples.
- When the target is an OpenAI-compatible endpoint, the prompt is portable: only `base_url`, `api_key` and `model` change.
