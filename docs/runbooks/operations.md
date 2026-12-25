# Operación y limpieza de staging

Desde Bash, en terraform/:

~~~bash
INSTANCE_ID=$(terraform output -raw instance_id)
REGION=$(terraform output -raw aws_region)
aws ssm describe-instance-information --region "$REGION" \
  --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
  --query 'InstanceInformationList[0].[PingStatus,AgentVersion]'
aws ssm start-session --region "$REGION" --target "$INSTANCE_ID"
~~~

Dentro de la sesión SSM, con permiso sudo:

~~~bash
sudo cloud-init status --wait
sudo test -f /opt/it-inventory/bootstrap-ready && echo READY
sudo docker version
sudo docker compose version
sudo docker ps
sudo docker volume ls
~~~

No muestres .env ni docker compose config (contienen password). Para ver app instala Session Manager Plugin y abre otro túnel desde PC:

~~~bash
aws ssm start-session --region "$REGION" --target "$INSTANCE_ID" \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["8000"],"localPortNumber":["18000"]}'
~~~

Abre localhost:18000 y /version, /health, /assets. Puerto local alternativo si está ocupado. App no pública.

Inspección de staging:

~~~bash
sudo docker ps
sudo docker system df
sudo df -h
sudo cat /opt/it-inventory/state/current
sudo cat /opt/it-inventory/state/previous
curl -fsS http://127.0.0.1:8000/health
curl -fsS http://127.0.0.1:8000/version
~~~

current/previous contienen solo digest+SHA; previous existe tras segundo deploy exitoso. Para logs usa docker logs --tail 50 CONTAINER y sanea antes de compartir.

## Rollback manual (modifica)

No ejecutar si Actions o Run Command está activo:

~~~bash
sudo /opt/it-inventory/scripts/rollback.sh
curl -fsS http://127.0.0.1:8000/version
curl -fsS http://127.0.0.1:8000/health
~~~

Si falla DB global, rollback de app no la arregla. No down -v ni prune --volumes. Si CD timeout, verifica Run Command en consola antes de reintentar.

## Destroy (requiere revisión)

1. STAGING_ENABLED=false, STAGING_TEST_FAILURE=false, elimina RELEASE_VERSION. Revisa Actions/SSM sin runs activos; cierra sesiones.
2. Guarda evidencia saneada. Desde terraform/ revisa plan:

~~~bash
terraform state list
terraform plan -destroy -out=cleanup.tfplan
# Revisa que solo afecte recursos del laboratorio.
terraform apply cleanup.tfplan
terraform state list
~~~

3. Comprueba recursos del proyecto y roles (no borrar ajenos):

~~~bash
aws ec2 describe-instances --region us-east-1 --filters Name=tag:Project,Values=docker-cicd Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down --query 'Reservations[].Instances[].InstanceId'
aws ec2 describe-volumes --region us-east-1 --filters Name=tag:Project,Values=docker-cicd
aws ec2 describe-vpcs --region us-east-1 --filters Name=tag:Project,Values=docker-cicd
aws ec2 describe-addresses --region us-east-1 --filters Name=tag:Project,Values=docker-cicd
aws iam get-role --role-name docker-cicd-staging-github
aws iam get-role --role-name docker-cicd-staging-ec2
aws iam get-instance-profile --instance-profile-name docker-cicd-staging-profile
aws iam list-open-id-connect-providers
~~~

Roles/profile de lab desaparecen; proveedor OIDC compartido permanece. EC2 terminada puede aparecer temporalmente. Billing se actualiza con demora; revisar costos y otras regiones por trabajos previos sin borrar recursos ajenos. Retener GitHub/GHCR, retirar variables staging obsoletas. La EBS se elimina con EC2: sus datos no son backup.
