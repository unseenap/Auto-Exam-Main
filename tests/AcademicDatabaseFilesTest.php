<?php
declare(strict_types=1);
define('BASE_PATH',dirname(__DIR__));require BASE_PATH.'/app/Support/helpers.php';require BASE_PATH.'/app/Foundation/Environment.php';require BASE_PATH.'/app/Foundation/DatabaseSchema.php';
App\Foundation\Environment::load(BASE_PATH.'/.env');$config=require BASE_PATH.'/config/database.php';
$db='gbu_full_install_'.bin2hex(random_bytes(4));
$pdo=new PDO("mysql:host={$config['host']};port={$config['port']};charset=utf8mb4",$config['username'],$config['password'],[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
function databaseFileCheck(bool $ok,string $message):void {if(!$ok)throw new RuntimeException($message);}
try{
    $pdo->exec('CREATE DATABASE `'.$db.'` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci');$pdo->exec('USE `'.$db.'`');
    $schema=App\Foundation\DatabaseSchema::forSelectedDatabase(file_get_contents(BASE_PATH.'/database/schema.sql'));
    $pdo->exec($schema);
    databaseFileCheck($pdo->query('SELECT DATABASE()')->fetchColumn()===$db,'Schema installation switched away from the configured database.');
    databaseFileCheck(count($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN))===48,'Clean schema does not contain every current table.');
    $cols=$pdo->query('SHOW COLUMNS FROM attendance_ufm')->fetchAll(PDO::FETCH_COLUMN);
    databaseFileCheck($cols===['attendance_id','first_copy_serial','second_copy_serial'],'UFM copy-serial schema is missing.');
    $column=$pdo->query("SHOW COLUMNS FROM students LIKE 'academic_session'")->fetch(PDO::FETCH_ASSOC);
    databaseFileCheck($column['Default']==='','Schema silently assigns students an old academic session.');
    $pdo->exec(file_get_contents(BASE_PATH.'/database/seed.sql'));
    $expected=['roles'=>8,'schools'=>8,'programmes'=>24,'batches'=>90,'courses'=>680,'programme_courses'=>3142];
    foreach($expected as $table=>$count)databaseFileCheck((int)$pdo->query('SELECT COUNT(*) FROM '.$table)->fetchColumn()===$count,'Full seed is incomplete: '.$table);
    $pdo->exec(file_get_contents(BASE_PATH.'/database/seed.sql'));
    foreach($expected as $table=>$count)databaseFileCheck((int)$pdo->query('SELECT COUNT(*) FROM '.$table)->fetchColumn()===$count,'Full seed duplicates records on rerun: '.$table);
    $orphans=(int)$pdo->query('SELECT COUNT(*) FROM programme_courses pc LEFT JOIN programmes p ON p.id=pc.programme_id LEFT JOIN courses c ON c.id=pc.course_id LEFT JOIN batches b ON b.id=pc.batch_id WHERE p.id IS NULL OR c.id IS NULL OR (pc.batch_id IS NOT NULL AND (b.id IS NULL OR b.programme_id<>pc.programme_id))')->fetchColumn();
    databaseFileCheck($orphans===0,'Curriculum programme/batch/course references do not agree.');
    foreach(['users','students','faculty','rooms','exam_cycles','examinations','attendance'] as $table)databaseFileCheck((int)$pdo->query('SELECT COUNT(*) FROM '.$table)->fetchColumn()===0,'Seed embedded operational data: '.$table);
    $blocked=false;try{App\Foundation\DatabaseSchema::forSelectedDatabase('Unexpected schema header');}catch(RuntimeException){$blocked=true;}
    databaseFileCheck($blocked,'Unexpected schema header was accepted without inspection.');
    echo "Database files: PASS (48 tables, configured database isolation, 680 courses / 3142 mappings, repeatable seed, valid references, no operational data)\n";
}finally{$pdo->exec('DROP DATABASE IF EXISTS `'.$db.'`');}
