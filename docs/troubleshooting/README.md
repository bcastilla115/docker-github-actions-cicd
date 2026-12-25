# Troubleshooting — escenarios previstos

| Síntoma | Verificar / acción |
|---|---|
| CI rojo | Pytest/Ruff/Trivy y commit; corregir PR, no saltar gate. |
| GHCR 403 | Visibilidad package, namespace/digest, conexión; público solo auditado, sin PAT en EC2. |
| OIDC AccessDenied | Trust aud/sub exacto, environment staging, main, ARN; jamás wildcard. |
| SSM offline | Agent, profile, DNS, egress 443, cloud-init; sin SSH público. |
| API 503 | Estado DB, DNS db, health y logs saneados; rollback app o diagnóstico de BD. |
| CD timeout | Comprobar estado Run Command y lock antes de retry. |
| Falta espacio | df -h y docker system df; preservar digest actual/anterior y volumen. |
| Release existe | Comparar digest; no sobrescribir, incrementar VERSION si corresponde. |

Registrar incidentes reales: descripción, consultas, cambios, pruebas, resultados y reversión. Los anteriores son escenarios, no incidencias ya realizadas.
