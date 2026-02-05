#!/usr/bin/env python3
"""
Repository Migration Orchestrator
Migrates repositories from Azure DevOps to GitHub using MCP tools
"""

import os
import sys
import json
import logging
import subprocess
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Tuple
import tempfile
import shutil

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('migration.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)


class MigrationConfig:
    """Configuration for repository migration"""

    def __init__(self, config_file: Optional[str] = None):
        self.ado_org = os.getenv('AZURE_DEVOPS_ORG', 'gmkavya')
        self.ado_project = os.getenv('AZURE_DEVOPS_PROJECT', 'DevSecOps')
        self.ado_token = os.getenv('AZURE_DEVOPS_PAT')

        self.github_org = os.getenv('GITHUB_ORGANIZATION', 'kavyagm')
        self.github_token = os.getenv('GITHUB_TOKEN')

        self.temp_dir = tempfile.mkdtemp(prefix='ado-migration-')

        if config_file and Path(config_file).exists():
            self.load_config(config_file)

        self.validate()

    def load_config(self, config_file: str):
        """Load configuration from JSON file"""
        with open(config_file, 'r') as f:
            config = json.load(f)
            for key, value in config.items():
                setattr(self, key, value)

    def validate(self):
        """Validate required configuration"""
        if not self.ado_token:
            raise ValueError("AZURE_DEVOPS_PAT environment variable is required")
        if not self.github_token:
            raise ValueError("GITHUB_TOKEN environment variable is required")

        logger.info(f"Configuration validated:")
        logger.info(f"  ADO Org: {self.ado_org}")
        logger.info(f"  ADO Project: {self.ado_project}")
        logger.info(f"  GitHub Org: {self.github_org}")
        logger.info(f"  Temp Directory: {self.temp_dir}")


class RepositoryMigrator:
    """Handles repository migration from Azure DevOps to GitHub"""

    def __init__(self, config: MigrationConfig):
        self.config = config
        self.audit_log = []

    def migrate_repository(
        self,
        ado_repo_name: str,
        github_repo_name: Optional[str] = None,
        visibility: str = "private"
    ) -> Dict:
        """
        Migrate a single repository from Azure DevOps to GitHub

        Args:
            ado_repo_name: Source repository name in Azure DevOps
            github_repo_name: Destination repository name (defaults to source name)
            visibility: GitHub repository visibility (public/private)

        Returns:
            Dict containing migration results
        """
        if not github_repo_name:
            github_repo_name = ado_repo_name

        start_time = datetime.utcnow()
        logger.info(f"Starting migration: {ado_repo_name} -> {github_repo_name}")

        try:
            # Step 1: Clone from Azure DevOps with full history
            ado_clone_url = self._get_ado_clone_url(ado_repo_name)
            local_path = Path(self.config.temp_dir) / ado_repo_name

            logger.info(f"Cloning from Azure DevOps: {ado_clone_url}")
            self._clone_repository(ado_clone_url, local_path, mirror=True)

            # Step 2: Validate repository contents
            validation_result = self._validate_repository(local_path, ado_repo_name)

            # Step 3: Create GitHub repository (via Terraform or API)
            logger.info(f"Creating GitHub repository: {github_repo_name}")
            github_url = self._create_github_repository(github_repo_name, visibility)

            # Step 4: Push to GitHub with all branches and tags
            logger.info(f"Pushing to GitHub: {github_url}")
            self._push_to_github(local_path, github_url)

            # Step 5: Validate migration
            validation_result = self._validate_migration(
                local_path,
                github_repo_name,
                ado_repo_name
            )

            end_time = datetime.utcnow()
            duration = (end_time - start_time).total_seconds()

            result = {
                "status": "success",
                "ado_repo": ado_repo_name,
                "github_repo": github_repo_name,
                "github_url": github_url,
                "start_time": start_time.isoformat(),
                "end_time": end_time.isoformat(),
                "duration_seconds": duration,
                "validation": validation_result
            }

            self._log_audit(result)
            logger.info(f"Migration completed successfully in {duration:.2f}s")

            return result

        except Exception as e:
            logger.error(f"Migration failed: {str(e)}", exc_info=True)
            result = {
                "status": "failed",
                "ado_repo": ado_repo_name,
                "github_repo": github_repo_name,
                "error": str(e),
                "start_time": start_time.isoformat()
            }
            self._log_audit(result)
            return result

        finally:
            # Cleanup
            if local_path.exists():
                shutil.rmtree(local_path, ignore_errors=True)

    def _get_ado_clone_url(self, repo_name: str) -> str:
        """Get Azure DevOps clone URL"""
        return f"https://{self.config.ado_org}@dev.azure.com/{self.config.ado_org}/{self.config.ado_project}/_git/{repo_name}"

    def _clone_repository(self, clone_url: str, local_path: Path, mirror: bool = False):
        """Clone repository with full history"""
        env = os.environ.copy()
        env['GIT_ASKPASS'] = 'echo'
        env['GIT_USERNAME'] = self.config.ado_org
        env['GIT_PASSWORD'] = self.config.ado_token

        if mirror:
            cmd = ['git', 'clone', '--mirror', clone_url, str(local_path)]
        else:
            cmd = ['git', 'clone', '--bare', clone_url, str(local_path)]

        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            env=env
        )

        if result.returncode != 0:
            raise RuntimeError(f"Git clone failed: {result.stderr}")

    def _validate_repository(self, repo_path: Path, repo_name: str) -> Dict:
        """Validate cloned repository"""
        logger.info(f"Validating repository: {repo_name}")

        # Get commit count
        result = subprocess.run(
            ['git', '--git-dir', str(repo_path), 'rev-list', '--all', '--count'],
            capture_output=True,
            text=True
        )
        commit_count = int(result.stdout.strip()) if result.returncode == 0 else 0

        # Get branch count
        result = subprocess.run(
            ['git', '--git-dir', str(repo_path), 'branch', '-r'],
            capture_output=True,
            text=True
        )
        branch_count = len(result.stdout.strip().split('\n')) if result.stdout.strip() else 0

        # Get tag count
        result = subprocess.run(
            ['git', '--git-dir', str(repo_path), 'tag'],
            capture_output=True,
            text=True
        )
        tag_count = len(result.stdout.strip().split('\n')) if result.stdout.strip() else 0

        validation = {
            "commits": commit_count,
            "branches": branch_count,
            "tags": tag_count,
            "valid": commit_count > 0
        }

        logger.info(f"Validation: {commit_count} commits, {branch_count} branches, {tag_count} tags")
        return validation

    def _create_github_repository(self, repo_name: str, visibility: str) -> str:
        """Create GitHub repository using GitHub CLI or API"""
        logger.info(f"Creating GitHub repository: {repo_name}")

        # Use GitHub CLI (gh)
        cmd = [
            'gh', 'repo', 'create',
            f"{self.config.github_org}/{repo_name}",
            f"--{visibility}",
            '--description', f"Migrated from Azure DevOps",
            '--disable-wiki',
            '--disable-issues'
        ]

        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            env={'GITHUB_TOKEN': self.config.github_token, **os.environ}
        )

        if result.returncode != 0 and "already exists" not in result.stderr:
            raise RuntimeError(f"Failed to create GitHub repository: {result.stderr}")

        return f"https://github.com/{self.config.github_org}/{repo_name}.git"

    def _push_to_github(self, repo_path: Path, github_url: str):
        """Push repository to GitHub with all branches and tags"""
        logger.info(f"Pushing to GitHub: {github_url}")

        # Configure authentication
        auth_url = github_url.replace(
            'https://',
            f'https://{self.config.github_token}@'
        )

        # Push with --mirror to preserve all branches and tags
        cmd = ['git', '--git-dir', str(repo_path), 'push', '--mirror', auth_url]

        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True
        )

        if result.returncode != 0:
            raise RuntimeError(f"Git push failed: {result.stderr}")

        logger.info("Push completed successfully")

    def _validate_migration(
        self,
        local_path: Path,
        github_repo_name: str,
        ado_repo_name: str
    ) -> Dict:
        """Validate migration success"""
        logger.info("Validating migration...")

        # Clone GitHub repo to temp location for validation
        github_url = f"https://github.com/{self.config.github_org}/{github_repo_name}.git"
        validation_path = Path(self.config.temp_dir) / f"{github_repo_name}-validation"

        try:
            self._clone_repository(github_url, validation_path, mirror=True)

            # Validate GitHub repo
            github_validation = self._validate_repository(validation_path, github_repo_name)
            local_validation = self._validate_repository(local_path, ado_repo_name)

            # Compare
            validation_passed = (
                github_validation["commits"] == local_validation["commits"] and
                github_validation["branches"] == local_validation["branches"] and
                github_validation["tags"] == local_validation["tags"]
            )

            return {
                "passed": validation_passed,
                "source": local_validation,
                "destination": github_validation,
                "message": "Migration validation passed" if validation_passed else "Mismatch detected"
            }

        finally:
            if validation_path.exists():
                shutil.rmtree(validation_path, ignore_errors=True)

    def _log_audit(self, result: Dict):
        """Log migration result to audit log"""
        self.audit_log.append(result)

        # Write to audit file
        audit_file = Path('migration-audit.jsonl')
        with open(audit_file, 'a') as f:
            f.write(json.dumps(result) + '\n')

    def save_audit_report(self, output_file: str = "migration-report.json"):
        """Save complete audit report"""
        report = {
            "migration_date": datetime.utcnow().isoformat(),
            "total_migrations": len(self.audit_log),
            "successful": sum(1 for r in self.audit_log if r["status"] == "success"),
            "failed": sum(1 for r in self.audit_log if r["status"] == "failed"),
            "migrations": self.audit_log
        }

        with open(output_file, 'w') as f:
            json.dump(report, f, indent=2)

        logger.info(f"Audit report saved to {output_file}")


def main():
    """Main migration orchestrator"""
    import argparse

    parser = argparse.ArgumentParser(description='Migrate repositories from Azure DevOps to GitHub')
    parser.add_argument('--config', help='Configuration file path')
    parser.add_argument('--repo', help='Specific repository to migrate')
    parser.add_argument('--all', action='store_true', help='Migrate all repositories')
    parser.add_argument('--visibility', default='private', choices=['public', 'private'], help='GitHub repository visibility')

    args = parser.parse_args()

    try:
        # Initialize configuration
        config = MigrationConfig(args.config)
        migrator = RepositoryMigrator(config)

        if args.repo:
            # Migrate single repository
            result = migrator.migrate_repository(args.repo, visibility=args.visibility)
            print(json.dumps(result, indent=2))

        elif args.all:
            # Migrate all repositories in project
            # This would use Azure DevOps MCP to list all repositories
            logger.info("Migrating all repositories...")
            # TODO: Implement bulk migration using MCP tools
            logger.warning("Bulk migration not yet implemented")

        else:
            parser.print_help()
            sys.exit(1)

        # Save audit report
        migrator.save_audit_report()

    except Exception as e:
        logger.error(f"Migration failed: {str(e)}", exc_info=True)
        sys.exit(1)


if __name__ == '__main__':
    main()
