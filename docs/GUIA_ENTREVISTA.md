# Defensa breve — DevOps Junior

| Archivo | Responsabilidad |
|---|---|
| app/main.py, database.py, models.py | API mínima, consulta PostgreSQL, health y version. |
| db/init.sql | Tabla y seed idempotente. |
| Dockerfile | Imagen, dependencias, usuario no root, healthcheck. |
| compose.yaml | API + DB local, red y volumen. |
| compose.staging.yaml | Ejecuta imagen por digest; no construye en EC2. |
| ci.yml | PR: lint, pruebas, build, smoke y scan. |
| cd.yml | Main: publicar, autorizar, OIDC, SSM, deploy, versión opcional. |
| scripts/deploy.sh | Pull, reemplazo API, health y rollback automático. |
| scripts/rollback.sh | Reversión manual al anterior. |
| scripts/smoke-test.sh | Health, assets y commit. |
| scripts/ssm-deploy.sh | Comando SSM, espera y código de salida. |
| scripts/common.sh | Operaciones comunes y lock de despliegue. |
| terraform/network.tf | VPC, subnet, IGW, rutas, SG sin ingreso. |
| terraform/main.tf | EC2, EBS, perfil y user-data. |
| terraform/iam.tf | IAM de EC2, confianza GitHub y permisos SSM. |
| terraform/user-data.sh | Instala Docker, genera credencial local y escribe scripts. |

1. ¿Por qué CI en PR y CD en main? Evitar cambios no validados.
2. ¿Tag vs digest? Tag referencia mutable; digest identifica manifiesto exacto.
3. ¿Compose? Dos servicios en un servidor, sin orquestador innecesario.
4. ¿Persistencia? Volumen pgdata separado del contenedor.
5. ¿OIDC y SSM? Credenciales AWS temporales y operación remota sin ingreso.
6. ¿Qué falla en rollback? Restaura app/config, no BD caída ni datos perdidos.
7. ¿Cómo validaste? Mostrar run fallido, versión anterior y smoke recuperado.
8. ¿Qué cambiarías para producción? HA, datos respaldados, aislamiento y monitoreo, según necesidad. No afirmar que ya se implementó.
