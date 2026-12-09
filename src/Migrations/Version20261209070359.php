<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261209070359 extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('CREATE TEMPORARY TABLE __temp__machine AS SELECT id, serie, marque FROM machine');
        $this->addSql('DROP TABLE machine');
        $this->addSql('CREATE TABLE machine (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, serie VARCHAR(255) NOT NULL, marque VARCHAR(255) NOT NULL, personne_id INTEGER NOT NULL, CONSTRAINT FK_1505DF84A21BD112 FOREIGN KEY (personne_id) REFERENCES personne (id) NOT DEFERRABLE INITIALLY IMMEDIATE)');
        $this->addSql('INSERT INTO machine (id, serie, marque) SELECT id, serie, marque FROM __temp__machine');
        $this->addSql('DROP TABLE __temp__machine');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_1505DF84AA3A9334 ON machine (serie)');
        $this->addSql('CREATE INDEX IDX_1505DF84A21BD112 ON machine (personne_id)');
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('CREATE TEMPORARY TABLE __temp__machine AS SELECT id, serie, marque FROM machine');
        $this->addSql('DROP TABLE machine');
        $this->addSql('CREATE TABLE machine (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, serie VARCHAR(255) NOT NULL, marque VARCHAR(255) NOT NULL)');
        $this->addSql('INSERT INTO machine (id, serie, marque) SELECT id, serie, marque FROM __temp__machine');
        $this->addSql('DROP TABLE __temp__machine');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_1505DF84AA3A9334 ON machine (serie)');
    }
}
