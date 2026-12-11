<?php
declare(strict_types=1);
define('BASE_PATH',dirname(__DIR__));
require BASE_PATH.'/app/Support/helpers.php';
require BASE_PATH.'/app/Foundation/Environment.php';
spl_autoload_register(static function(string $class):void {
    if(str_starts_with($class,'App\\'))require BASE_PATH.'/app/'.str_replace('\\','/',substr($class,4)).'.php';
});
App\Foundation\Environment::load(BASE_PATH.'/.env');
$config=require BASE_PATH.'/config/database.php';
$testDb='gbu_seed_test_'.bin2hex(random_bytes(4));
$pdo=new PDO("mysql:host={$config['host']};port={$config['port']};charset=utf8mb4",$config['username'],$config['password'],[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION]);
function seedCheck(bool $ok,string $message):void {if(!$ok)throw new RuntimeException($message);}
try{
    $pdo->exec(str_replace('gbu_exam_operations',$testDb,file_get_contents(BASE_PATH.'/database/schema.sql')));
    $seed=file_get_contents(BASE_PATH.'/database/seed.sql');$pdo->exec($seed);
    $tables=['programmes','batches','courses','programme_courses'];
    $counts=static function()use($pdo,$tables):array {
        $out=[];foreach($tables as $table)$out[$table]=(int)$pdo->query('SELECT COUNT(*) FROM '.$table)->fetchColumn();return $out;
    };
    $first=$counts();
    $pdo->exec("UPDATE batches b JOIN programmes p ON p.id=b.programme_id SET b.status='completed' WHERE p.code='UVL' AND b.label='UVL 2024-2028'");
    $pdo->exec("UPDATE programme_courses pc JOIN programmes p ON p.id=pc.programme_id JOIN batches b ON b.id=pc.batch_id JOIN courses c ON c.id=pc.course_id SET pc.course_credits=4.5,pc.subject_priority=75 WHERE p.code='UVL' AND b.label='UVL 2024-2028' AND c.code='EV301'");
    $pdo->exec($seed);seedCheck($counts()===$first,'Seed rerun added duplicate records.');
    $pdo->exec(file_get_contents(BASE_PATH.'/database/ict-december-2026.sql'));
    seedCheck($counts()===$first,'Standalone ICT setup diverges from the baseline.');
    seedCheck($pdo->query("SELECT b.status FROM batches b JOIN programmes p ON p.id=b.programme_id WHERE p.code='UVL' AND b.label='UVL 2024-2028'")->fetchColumn()==='completed','Seed reset an existing completed cohort.');
    $metadata=$pdo->query("SELECT pc.course_credits,pc.subject_priority FROM programme_courses pc JOIN programmes p ON p.id=pc.programme_id JOIN batches b ON b.id=pc.batch_id JOIN courses c ON c.id=pc.course_id WHERE p.code='UVL' AND b.label='UVL 2024-2028' AND c.code='EV301'")->fetch(PDO::FETCH_ASSOC);
    seedCheck((float)$metadata['course_credits']===4.5&&(int)$metadata['subject_priority']===75,'Seed reset edited curriculum metadata.');
    seedCheck((int)$pdo->query("SELECT COUNT(*) FROM programmes WHERE code='UEV'")->fetchColumn()===0,'Provisional duplicate VLSI programme was seeded.');
    seedCheck($pdo->query("SELECT name FROM courses WHERE code='CS310'")->fetchColumn()==='Computer Networks','Approved CS310 title is missing.');
    seedCheck($pdo->query("SELECT name FROM courses WHERE code='CA623'")->fetchColumn()==='Generative AI','Fresh baseline CA623 title contradicts the source date sheet.');
    seedCheck((int)$pdo->query("SELECT duration_semesters FROM programmes WHERE code='IEC'")->fetchColumn()===10,'Integrated ECE does not support semester 9.');
    $rows=(new App\Import\TabularReader())->read(BASE_PATH.'/storage/datasets/ict-end-semester-december-2026.csv','csv');
    $headers=array_shift($rows);seedCheck(count($rows)===314,'Canonical date sheet must have 314 rows.');
    $find=$pdo->prepare('SELECT COUNT(*) FROM programme_courses pc JOIN programmes p ON p.id=pc.programme_id JOIN batches b ON b.id=pc.batch_id JOIN courses c ON c.id=pc.course_id WHERE p.code=? AND b.label=? AND pc.semester=? AND pc.section=? AND c.code=?');
    foreach($rows as $i=>$values){
        $r=array_combine($headers,$values);$find->execute([$r['Programme Code'],$r['Batch Label'],$r['Semester'],$r['Section'],$r['Course Code']]);
        seedCheck((int)$find->fetchColumn()===1,'Missing/duplicated curriculum for CSV row '.($i+2));
    }
    seedCheck((int)$pdo->query('SELECT COUNT(*) FROM roles')->fetchColumn()===8,'Baseline roles changed.');
    foreach(['users','students','exam_cycles','examinations'] as $table)seedCheck((int)$pdo->query('SELECT COUNT(*) FROM '.$table)->fetchColumn()===0,'Baseline created operational records in '.$table);
    echo "Seed: PASS (repeatable, all 314 ICT mappings, canonical UVL code, metadata preservation, no operational records)\n";
}finally{
    $pdo->exec('DROP DATABASE IF EXISTS `'.$testDb.'`');
}
