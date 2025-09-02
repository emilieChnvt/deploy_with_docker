<?php
namespace App\Controller;

use Endroid\QrCode\Builder\Builder;
use Endroid\QrCode\Encoding\Encoding;
use Endroid\QrCode\Writer\PngWriter;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;

final class QrCodeController extends AbstractController
{
    #[Route('/home', name: 'app_qr_code_generator')]
    public function index(): Response
    {



        $builder = new Builder(
            writer: new PngWriter(),
            data: 'test',
            encoding: new Encoding('UTF-8'),
            size: 300,
            margin: 10,

        );

        $result = $builder->build();

        // Extraire la Data URI du résultat (image sous forme de chaîne binaire encodée en base64)
        $qrCodeDataUri = $result->getDataUri();

        // Passer la Data URI à la vue Twig
        return $this->render('qr_code/index.html.twig', [
            'controller_name' => 'QrCodeGeneratorController',
            'qrCodeDataUri' => $qrCodeDataUri,  // Passer la Data URI pour l'affichage
        ]);
    }
}


