<?php

namespace App\Controller;

use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;

final class AtelierController extends AbstractController
{
    #[Route('/atelier', name: 'atelier')]
    public function index(): Response
    {
        return new Response('Atelier Solidaire : espace des techniciens');
    }
}
