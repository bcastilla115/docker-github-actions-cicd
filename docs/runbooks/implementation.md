# Implementación por bloques — Proyecto 02

Ejecutar, comprender y validar. Los archivos están escritos; las pruebas de AWS/GitHub serán realizadas por Bryan. Windows: PowerShell para Git/Docker/Terraform/AWS CLI. Usar WSL2 para Bash y pruebas de scripts.

## 0. Preflight (solo consultas)

~~~powershell
git --version
docker version
docker compose version
terraform -version
aws --version
aws sts get-caller-identity
aws configure get region
~~~

Comprueba Billing > Credits (saldo informado US$120, fecha de expiración), presupuesto US$5–10, región y cuenta. No compartas claves, tokens ni el state. Budget no detiene cargos. Ruta: D:\DevOps\Projects\docker-github-actions-cicd. La app es equivalente mínimo; no se tuvo acceso a la fuente original del LAB WEB 02. Si recuperas ese código, revisamos antes de sustituir.

## 1. Local: Docker y pruebas

~~~powershell
Copy-Item .env.example .env
notepad .env
docker compose up -d --build
docker compose ps
Invoke-RestMethod http://127.0.0.1:8000/health
Invoke-RestMethod http://127.0.0.1:8000/assets
Invoke-RestMethod http://127.0.0.1:8000/version
docker compose logs --tail 30 app
~~~

Reemplaza password local de ejemplo; nunca subir .env. Abre localhost:8000 y /docs. PostgreSQL no publica 5432. Prueba persistencia con un registro nuevo (no solamente datos seed):

~~~powershell
docker compose exec db psql -U inventory_app -d it_inventory -c "INSERT INTO assets(hostname,tipo,estado) VALUES ('SRV-PERSIST','Server','Operational') ON CONFLICT (hostname) DO NOTHING;"
docker compose down
docker compose up -d
Invoke-RestMethod http://127.0.0.1:8000/assets
~~~

Debe conservar SRV-PERSIST; down -v lo eliminaría. Ajusta usuario/BD si los modificaste. Desde WSL, /mnt/d/DevOps/Projects/docker-github-actions-cicd:

~~~bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
python -m ruff check app tests
python -m pytest -q
bash scripts/smoke-test.sh
~~~

Los dos tests PostgreSQL real se omiten sin RUN_DB_TESTS=1; CI les provee BD efímera. El smoke requiere que WSL alcance el puerto de Docker Desktop. Las imágenes se fijaron por digest resuelto del registry, pero debes confirmar pull/arquitectura y ejecutar Trivy. Si scan falla por vulnerabilidades corregibles, actualizar base/dependencias y revisar, no desactivar gate.

## 2. Git, GHCR y CI

Crea repo vacío docker-github-actions-cicd en GitHub, privado mientras auditas; no inicializar con README remoto. En Settings > Secrets and variables > Actions > Variables, crea STAGING_ENABLED=false antes del primer push. No se crea infraestructura todavía.

~~~powershell
git init -b main
git status --short
git check-ignore -v .env terraform/terraform.tfvars terraform/terraform.tfstate
git add .
git diff --cached --stat
git diff --cached --check
git commit -m "chore: initialize docker delivery portfolio"
git remote add origin https://github.com/bcastilla115/docker-github-actions-cicd.git
git push -u origin main
~~~

CD puede publicar aunque staging apagado. Revisa historial, archivos y package; después autoriza visibilidad pública para portafolio y GHCR. Package puede ser privado independientemente del repo; prueba pull anónimo del digest. Auditoría antes de publicar es obligatoria.

Configura main protegido: Pull Request y check CI / validate (selecciona el nombre real tras primer PR); no bypass normal. Si plan privado no permite protecciones, primero hazlo público tras revisión. No fingir revisión independiente si eres único colaborador.

Prueba negativa:

~~~powershell
git switch -c feature/ci-check
# Modifica temporalmente una aserción de test y revisa diff.
git add tests
git commit -m "test: demonstrate CI gate failure"
git push -u origin feature/ci-check
# Abre PR, verifica check rojo; NO merge.
# Corrige la aserción y revisa diff.
git add tests
git commit -m "fix: restore passing assertion"
git push
# Espera PASS, merge en GitHub.
git switch main
git pull --ff-only
~~~

Registra SHA y digest que muestra CD. No confundir tag mutable con digest inmutable.

## 3. Staging AWS (solo después de aprobación)

Crea environment staging en GitHub, restringido a main y required reviewer con autorización explícita; portafolio individual permite autoaprobación. Si tu plan no lo permite, pausa antes de crear rol. Mantén STAGING_ENABLED=false.

Verifica AMI oficial Ubuntu 24.04 LTS de Canonical y región. Ejemplo Bash:

~~~bash
aws ec2 describe-images --region us-east-1 --owners 099720109477 \
  --filters 'Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*' \
  'Name=architecture,Values=x86_64' 'Name=state,Values=available' \
  --query 'sort_by(Images,&CreationDate)[-1].[ImageId,Name,OwnerId,Architecture]' --output table
aws iam list-open-id-connect-providers
~~~

Si no devuelve AMI, verifica el nombre real desde consola Canonical; no inventar ID. Usa ARN de provider token.actions.githubusercontent.com si existe; no lo importes ni destruyas. Solo create_oidc_provider=true si no hay ninguno y será exclusivo del proyecto.

**OIDC nuevo:** los repos creados desde 15/07/2026 utilizan subject inmutable con owner ID y repo ID. Tras publicar, consulta los IDs desde PowerShell:

~~~powershell
$r = Invoke-RestMethod 'https://api.github.com/repos/bcastilla115/docker-github-actions-cicd'
"repo:$($r.owner.login)@$($r.owner.id)/$($r.name)@$($r.id):environment:staging"
~~~

Confirma subject exacto y configuración OIDC de GitHub; nunca imprimir token ni usar wildcard. Para repo antiguo legacy, su subject exacto puede no contener IDs.

~~~powershell
Set-Location terraform
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan -out=staging.tfplan
~~~

Completa ami_id, github_oidc_subject, create_oidc_provider y oidc_provider_arn según cuenta. Revisa costos, plan y scope: 1 EC2, VPC, subnet, IGW, SG sin ingress, gp3 20GB, IAM; no ALB/NAT/RDS. Versiona lockfile, no .tfstate/.tfvars/plan. Después de autorización:

~~~powershell
terraform apply staging.tfplan
terraform output
~~~

No pegues outputs con IDs públicos. Verifica SSM Online y bootstrap-ready (operaciones). No habilitar CD con cloud-init incompleto ni abrir SSH para solucionarlo.

## 4. CD y rollback reales

Variables **environment staging**: AWS_ROLE_ARN=deploy_role_arn, AWS_REGION=aws_region, STAGING_INSTANCE_ID=instance_id, STAGING_TEST_FAILURE=false. Variables **repositorio**: STAGING_ENABLED=true solo tras bootstrap, RELEASE_VERSION=1.0.0 para primera release.

Haz un PR pequeño (por ejemplo documentación), merge; CI y CD deben pasar. Aprueba staging con commit/digest verificado. Guarda versión y smoke. Release opcional etiqueta v1.0.0 del mismo digest; no rebuild. Elimina RELEASE_VERSION después; no sobrescribir otra release.

Para segunda versión, rama feature/version-1-1, cambia VERSION a 1.1.0 y un texto UI simple. Activa STAGING_TEST_FAILURE=true (environment), RELEASE_VERSION=1.1.0 (repo), merge y aprueba una sola vez. Debe publicar candidato sano y fallar al ejecutar en staging con hostname DB inválido; rollback recupera anterior y CD queda rojo.

Restablece STAGING_TEST_FAILURE=false inmediatamente; un nuevo PR pequeño con VERSION 1.1.0 vuelve a desplegar. Verifica /version, /assets, /health y tag v1.1.0. Limpia RELEASE_VERSION. Crea GitHub Releases apuntando a los commits probados y sus digests si deseas. No fingas evidencias.

## 5. Cierre

Consulta [operaciones](operations.md); deshabilita staging, guarda evidencia y destruye. El proyecto está terminado solo tras pruebas reales, recuperación, cleanup y defensa. Explicar cada archivo por finalidad, no teoría excesiva.
