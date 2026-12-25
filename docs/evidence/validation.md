# Validation record — 25/12/2026

Esta bitácora se refiere exclusivamente a las comprobaciones realizadas al preparar el paquete. NO es evidencia de un despliegue AWS o un pipeline remoto. Bryan completará la matriz con outputs reales.

## Comprobaciones ejecutadas en el entorno de preparación

| Verificación | Resultado |
|---|---|
| Instalación Python 3.12 de dependencias runtime/dev | PASA; versiones exactas resueltas y fijadas |
| Ruff (app y tests) | PASA |
| Pytest | 10 PASA, 2 omitidas (PostgreSQL real) |
| Control Bash simulado | 4 dentro de las 10 pruebas: deploy correcto + rollback automático, primer fallo sin previo, rollback manual, entrada inválida (ver tests) |
| Bash syntax | PASA, 6 scripts y user-data renderizado |
| YAML y HCL parseo | PASA |
| Actionlint 1.7.12 (ci.yml y cd.yml) | PASA (validación estática, no ejecución en GitHub) |
| Terraform 1.15.8 init -backend=false | PASA, provider AWS 6.75.0 firmado instalado |
| Terraform fmt -check | PASA |
| Terraform providers lock windows_amd64 + linux_amd64 | PASA, .terraform.lock.hcl generado |
| Terraform validate | PENDIENTE: proveedor no puede iniciar socket UNIX (Operation not permitted); ejecutar en PC |
| User-data renderizado y gzip | PASA Bash parseo y tamaño inferior a 16 KiB; no ejecutado en EC2 |
| Digests base Python, PostgreSQL y Trivy | PASA resolución de manifest y coincidencia SHA256 del cuerpo; pull/exec pendientes |
| PostgreSQL real | PENDIENTE: servidor temporal no pudo crear socket AF_UNIX en entorno de preparación |
| Docker / Compose / Trivy real | PENDIENTE, Docker no instalado en este entorno |
| GitHub / AWS / SSM | PENDIENTE; no se publicaron repositorios ni se crearon recursos |

Salida pytest final:

~~~
...s......s.  [100%]
10 passed, 2 skipped
~~~

La simulación de scripts usa un Docker ficticio y smoke ficticio para verificar ramas de control y archivos de estado; no demuestra que Compose o SSM hayan funcionado. El gate Trivy puede bloquear dependencias o imágenes por vulnerabilidades actuales; no se presumen resultados verdes.

## Matriz de aceptación V1.0 para ejecución real

| ID | PASA cuando | Estado |
|---|---|---|
| T01 | Local /health 200, /assets lista, /version | Pendiente Docker |
| T02 | Pytest completo con PostgreSQL efímero | Parcial: 10/12 |
| T03 | Registro nuevo persiste entre recreaciones | Pendiente |
| T04 | Build/scan real sin vulnerabilidades bloqueantes | Pendiente |
| T05 | PR fallido no permite merge | Pendiente |
| T06 | PR corregido permite merge | Pendiente |
| T07 | GHCR SHA/digest, pull público | Pendiente |
| T08 | Plan/apply; SSM online; SG 0 ingress | Pendiente |
| T09 | OIDC credenciales temporales, autorización | Pendiente |
| T10 | Versiones 1.0.0 y 1.1.0 sanas en staging | Pendiente |
| T11 | Fallo controlado candidato; digest previo sano + CD rojo | Parcial: simulación |
| T12 | Auditoría de secretos, contexto e historial | Pendiente historial remoto |
| T13 | Destroy, recursos ausentes y Billing revisado | Pendiente |
| T14 | Defensa personal reproducible | Pendiente |

## Evidencias a guardar

Guardar URLs de PR, runs Actions, digest, imágenes de aplicación, versión/health antes y después del rollback, plan/destroy saneados, resumen de Billing. No almacenar llaves, .env, token OIDC, archivos state, plan ni credenciales.

**No publicar ni presentar como proyecto terminado hasta completar la matriz.**
