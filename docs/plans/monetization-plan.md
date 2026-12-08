# Monetização — Pantry App (pesquisa + validação)

## Plano original (monetization-researcher)
- Modelo recomendado: híbrido ads (AdMob) + assinatura Pro (US$2,99/mês, US$19,99/ano, vitalício US$29,99; BR R$14,90/R$99,90/R$149,90)
- Pacotes: google_mobile_ads, purchases_flutter (RevenueCat) ou in_app_purchase, user_messaging_platform (UMP GDPR/LGPD)
- Gating: free = core completo (scan, validade, compras, Nutri-Score, até 2 despensas); Pro = despensas ilimitadas, backup/sync (Drive), temas, widgets, stats
- Recusar IAP de doação (só ONGs verificadas podem)
- Roadmap 5 fases: UMP+Data Safety+banner → intersticial → IAP Pro → backup Drive → otimização
- Métricas: ARPDAU/ARPPU, conversão free→Pro 0,5–2%, churn <5%/mês, refund <1%

## Validação (monetization-validator) — correções importantes
- eCPM banner BR é US$0,10–0,60 (não 0,50–2,00); US$3–8 é intersticial/rewarded tier-1 EUA
- 10k MAU majoritariamente BR: receita realista ~US$20–80/mês total (não US$80–750); descontar 15–30% Play + impostos (WHT/ISS/PIS/COFINS)
- Ordem do roadmap corrigida: compliance → IAP Pro (RevenueCat) → banner apenas → backup local → Drive (escopo drive.appdata/drive.file, OAuth verification) → A/B
- Omissões a fechar: app-ads.txt, AD_ID no Data Safety, restore purchases obrigatório, sandbox/license testers, política de reembolso (48h automático), COPPA/target audience, exclusão de conta (se houver login), OAuth verification p/ Drive, RevenueCat gratuito até US$2,5k MRR depois ~1%
- Verdict: viável, mas recalcular receita e reordenar roadmap antes de implementar
