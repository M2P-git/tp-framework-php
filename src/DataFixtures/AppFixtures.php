<?php

namespace App\DataFixtures;

use App\Entity\Intervention;
use App\Entity\Machine;
use App\Entity\Personne;
use App\Entity\Piece;
use Doctrine\Bundle\FixturesBundle\Fixture;
use Doctrine\Persistence\ObjectManager;

class AppFixtures extends Fixture
{
    public function load(ObjectManager $manager): void
    {
        $nadia = (new Personne())->setNom('Nadia')->setTelephone('0600000001');
        $karim = (new Personne())->setNom('Karim')->setTelephone('0600000002');

        $a12 = (new Machine())->setSerie('A12')->setMarque('Lenovo')->setPersonne($nadia);
        $c19 = (new Machine())->setSerie('C19')->setMarque('HP')->setPersonne($nadia);
        $b07 = (new Machine())->setSerie('B07')->setMarque('Dell')->setPersonne($karim);

        $ecran = (new Piece())->setNom('Ecran 14 pouces');
        $ssd = (new Piece())->setNom('Disque SSD 256 Go');
        $nappe = (new Piece())->setNom("Nappe d'écran");
        $batterie = (new Piece())->setNom('Batterie 45 Wh');

        $interventions = [
            (new Intervention())->setMachine($a12)->setDescription('Disque lent')->setStatut('clos')->addPiece($ssd),
            (new Intervention())->setMachine($a12)->setDescription('Ecran noir')->addPiece($ecran)->addPiece($nappe),
            (new Intervention())->setMachine($c19)->setDescription('Disque plein')->setStatut('clos')->addPiece($ssd),
            (new Intervention())->setMachine($b07)->setDescription('Batterie faible')->setStatut('clos')->addPiece($batterie),
            (new Intervention())->setMachine($c19)->setDescription('Clavier bloque')->setStatut('en_cours'),
        ];

        foreach ([$nadia, $karim, $a12, $c19, $b07, $ecran, $ssd, $nappe, $batterie, ...$interventions] as $objet) {
            $manager->persist($objet);
        }
        $manager->flush();
    }
}
