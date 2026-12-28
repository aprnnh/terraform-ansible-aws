# AWS Infrastructure Provisioning with Terraform and Ansible

Terraform creates the AWS resources. Ansible then configures the server and runs the app.

    Your laptop
      |-- terraform apply  --> VPC, 2 subnets, security group, EC2, IAM role, S3
      |-- ansible-playbook --> installs Docker on EC2 and runs the app
    Browser --> http://<EC2 public IP>

## Before you start
- An AWS account. EC2 and public IPs can cost money or use credits, so set a budget alert and do Step 7.
- Linux (Ubuntu). On Windows, run `wsl --install` in PowerShell as administrator, then work inside Ubuntu.
- Keep the project in your Linux home folder (`~`), not under `/mnt/c`.

## Step 1: Install the tools

    sudo apt update
    sudo apt install -y ansible unzip curl gnupg git

    # Terraform
    curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo $VERSION_CODENAME) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
    sudo apt update && sudo apt install -y terraform

    # AWS CLI
    curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip
    unzip awscliv2.zip && sudo ./aws/install

Check: `terraform -version`, `ansible --version`, `aws --version`

## Step 2: Connect to AWS
In the AWS console: IAM > Users > create a user for this practice > attach permissions > create an access key for CLI use.
The user needs rights for EC2, VPC, S3 and IAM (AmazonEC2FullAccess, AmazonVPCFullAccess, AmazonS3FullAccess, IAMFullAccess).
These are broad, so delete the access key when you finish.

    aws configure            # paste key, secret; region: ap-south-1; output: json
    aws sts get-caller-identity

Never put access keys in your code or on GitHub.

## Step 3: Create an SSH key

    ssh-keygen -t ed25519 -f ~/.ssh/devops_key -N ""

## Step 4: Create the infrastructure

    cd terraform
    echo "my_ip = \"$(curl -s https://checkip.amazonaws.com)/32\"" > terraform.tfvars
    terraform init
    terraform fmt
    terraform validate
    terraform plan       # read what will be created
    terraform apply      # type yes

Note the `public_ip`, `app_url` and `bucket_name` shown at the end.

## Step 5: Configure the server with Ansible

    cd ../ansible
    ansible web -m ping
    ansible-playbook playbook.yml

If ping fails right after apply, wait a minute and try again.

## Step 6: Verify
1. Open the `app_url` in a browser. You should see the nginx welcome page.
2. Run `ansible-playbook playbook.yml` again. Tasks should show `ok` rather than `changed` (idempotency).
3. Check that the server can read the bucket through the IAM role, with no keys on it:

       ssh -i ~/.ssh/devops_key ubuntu@<public_ip>
       sudo docker run --rm --network host amazon/aws-cli s3 ls s3://<bucket_name>

   No error means it works (the bucket is empty, so nothing is listed).

Take screenshots of the apply output, the playbook output, the AWS console and the browser.

**Use your project 1 app:** in `playbook.yml`, set `app_image` to your Docker Hub image
(for example `yourname/yourapp:latest`) and set `container_port`, then run the playbook again.
The image must be public and built for x86_64.

## Step 7: Delete everything

    cd ../terraform
    terraform destroy    # type yes

## Step 8: Push to GitHub

    cd ..
    git init
    git add .
    git status           # no .tfstate or .tfvars files should be listed
    git commit -m "AWS provisioning with Terraform and Ansible"
    git branch -M main
    git remote add origin https://github.com/aprnnh/terraform-ansible-aws.git
    git push -u origin main

Create the empty repository on GitHub first.

## Common errors
| Error | Fix |
|---|---|
| `UnauthorizedOperation` / `AccessDenied` | The IAM user is missing a permission from Step 2 |
| Instance type not Free Tier eligible | Run `terraform apply -var instance_type=<an eligible type>` |
| SSH times out | Your IP changed. Re-run the `echo` line and `terraform apply` |
| `UNPROTECTED PRIVATE KEY FILE` | `chmod 600 ~/.ssh/devops_key` |
| Ansible ignores `ansible.cfg` | The folder is under `/mnt/c`. Move it to `~` |

## Interview questions
- **Terraform vs Ansible?** Terraform creates infrastructure; Ansible configures what runs on it.
- **What is the state file?** Terraform's record of what it created. It can hold sensitive values, so it stays out of Git.
- **What makes a subnet public?** A route to an internet gateway.
- **Why an IAM role instead of access keys on EC2?** The server gets temporary credentials and no secret is stored on it.
- **What is idempotency?** Running the same code again makes no changes if the system is already in the desired state.
