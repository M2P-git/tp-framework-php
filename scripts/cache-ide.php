<?php
// Copie de lecture pour l'IDE Windows. L'application utilise toujours /app/vendor.
// La copie précédente est d'abord vidée : après le passage de Laravel (séance 4) à Symfony (séance 5), elle ne garde
// pas les paquets de l'autre framework.
$source = dirname(__DIR__).'/vendor';
$destination = dirname(__DIR__).'/.ide-vendor';
if (!is_dir($source)) { fwrite(STDERR, "Installer d'abord Composer.\n"); exit(1); }
if (is_dir($destination)) {
    $anciens = new RecursiveIteratorIterator(
        new RecursiveDirectoryIterator($destination, FilesystemIterator::SKIP_DOTS),
        RecursiveIteratorIterator::CHILD_FIRST
    );
    foreach ($anciens as $ancien) {
        $ancien->isDir() && !$ancien->isLink() ? rmdir($ancien->getPathname()) : unlink($ancien->getPathname());
    }
}
$files = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($source, FilesystemIterator::SKIP_DOTS));
$count = 0;
foreach ($files as $file) {
    if (!$file->isFile() || $file->getExtension() !== 'php') { continue; }
    $relative = substr($file->getPathname(), strlen($source) + 1);
    $target = $destination.'/'.$relative;
    if (!is_dir(dirname($target))) { mkdir(dirname($target), 0777, true); }
    if (!copy($file->getPathname(), $target)) { throw new RuntimeException('Copie IDE impossible'); }
    $count++;
}
echo "Cache IDE : $count fichiers PHP. Ne pas modifier cette copie.\n";
