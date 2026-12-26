# Troubleshooting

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

## Incidencias observadas — 25/12/2026

| Incidencia | Causa y tratamiento | Resultado |
|---|---|---|
| Trivy cache cleanup failed | Archivos creados con otro propietario. PR #1 ejecutó el escáner con UID/GID del runner y eliminó permisos 777 innecesarios. | CI y CD posteriores exitosos; gate de seguridad conservado. |
| EC2 DescribeImages en us-east-1 denegado | Denegación explícita SCP. Se verificó la región previamente utilizada y permitida, us-east-2. No se modificó la SCP. | AMI verificada; Terraform desplegó en Ohio. |
| Terraform plan en PowerShell | Interpretación del argumento -out. Se delimitó el argumento completo con comillas. | Plan guardado y aplicado correctamente. |
| Candidato v1.1.0 fallido (prueba controlada) | STAGING_TEST_FAILURE=true configura un hostname incorrecto de PostgreSQL para el candidato. Smoke test falló y el script restauró la aplicación anterior. | Rollback PASS, CD rojo esperado; recuperación v1.0.0 comprobada. La segunda ejecución con el fallo desactivado desplegó v1.1.0 correctamente. |
