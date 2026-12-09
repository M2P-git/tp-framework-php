<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261209070442 extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('CREATE TABLE intervention (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, description VARCHAR(255) NOT NULL, statut VARCHAR(255) NOT NULL, date_depot DATETIME NOT NULL, machine_id INTEGER NOT NULL, CONSTRAINT FK_D11814ABF6B75B26 FOREIGN KEY (machine_id) REFERENCES machine (id) NOT DEFERRABLE INITIALLY IMMEDIATE)');
        $this->addSql('CREATE INDEX IDX_D11814ABF6B75B26 ON intervention (machine_id)');
        $this->addSql('CREATE TABLE intervention_piece (intervention_id INTEGER NOT NULL, piece_id INTEGER NOT NULL, PRIMARY KEY (intervention_id, piece_id), CONSTRAINT FK_31AF17A78EAE3863 FOREIGN KEY (intervention_id) REFERENCES intervention (id) ON DELETE CASCADE NOT DEFERRABLE INITIALLY IMMEDIATE, CONSTRAINT FK_31AF17A7C40FCFA8 FOREIGN KEY (piece_id) REFERENCES piece (id) ON DELETE CASCADE NOT DEFERRABLE INITIALLY IMMEDIATE)');
        $this->addSql('CREATE INDEX IDX_31AF17A78EAE3863 ON intervention_piece (intervention_id)');
        $this->addSql('CREATE INDEX IDX_31AF17A7C40FCFA8 ON intervention_piece (piece_id)');
        $this->addSql('CREATE TABLE piece (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, nom VARCHAR(255) NOT NULL)');
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('DROP TABLE intervention');
        $this->addSql('DROP TABLE intervention_piece');
        $this->addSql('DROP TABLE piece');
    }
}
