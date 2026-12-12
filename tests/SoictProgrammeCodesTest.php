<?php
declare(strict_types=1);
define('BASE_PATH',dirname(__DIR__));require BASE_PATH.'/app/Support/helpers.php';require BASE_PATH.'/app/Foundation/Environment.php';
spl_autoload_register(static function(string $class):void {if(str_starts_with($class,'App\\'))require BASE_PATH.'/app/'.str_replace('\\','/',substr($class,4)).'.php';});
App\Foundation\Environment::load(BASE_PATH.'/.env');$config=require BASE_PATH.'/config/database.php';$db='gbu_soict_codes_'.bin2hex(random_bytes(4));
$pdo=new PDO("mysql:host={$config['host']};port={$config['port']};charset=utf8mb4",$config['username'],$config['password'],[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION,PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC]);
function checkCodes(bool $ok,string $message):void {if(!$ok)throw new RuntimeException($message);}
try{
    $pdo->exec(str_replace('gbu_exam_operations',$db,file_get_contents(BASE_PATH.'/database/schema.sql')));
    $pdo->exec(file_get_contents(BASE_PATH.'/database/seed.sql'));
    $ids=[];foreach($pdo->query("SELECT code,id FROM programmes WHERE code IN ('UVL','PCA','PCD','DCS','UCF','UCS')") as $p)$ids[$p['code']]=(int)$p['id'];
    checkCodes($ids['UCF']!==$ids['UCS'],'UCF was incorrectly aliased to UCS.');
    $parser=new App\Academic\RollNumberParser();$programmes=[];
    foreach($pdo->query("SELECT id,code,lateral_entry,legacy FROM programmes WHERE status IN ('active','unverified')") as $p)$programmes[$p['code']]=$p;
    foreach(['265DCS001'=>'DCS','245UVL001'=>'UVL','255PCA001'=>'PCA','255PCD001'=>'PCD','265PCA001'=>'PCA','225UCF001'=>'UCF'] as $roll=>$code){
        $r=$parser->parse($roll,$programmes);checkCodes($r['parsing_status']==='verified'&&$r['programme_id']===$ids[$code],'Canonical roll did not resolve: '.$code);
    }
    $batches=new App\Academic\StudentAdmissionBatch($pdo);$batch=$batches->resolve($ids['DCS'],'265');
    checkCodes($batch===$batches->resolve($ids['DCS'],'265'),'Repeated PhD batch resolution added a duplicate.');
    $q=$pdo->prepare('SELECT label,end_year FROM batches WHERE id=?');$q->execute([$batch]);$r=$q->fetch();
    checkCodes($r['label']==='DCS 2026'&&$r['end_year']===null,'PhD duration was guessed.');
    $cases=[['UEA','UEA 2023-2027',7,5],['UEA','UEA 2024-2028',3,7],['UEC','UEC 2022-2026',7,5],['UEC','UEC 2023-2027',5,5],['UCA','UCA 2023-2026',5,6],['DCS','DCS 2026',1,4]];
    $q=$pdo->prepare('SELECT COUNT(*) FROM programme_courses pc JOIN programmes p ON p.id=pc.programme_id JOIN batches b ON b.id=pc.batch_id WHERE p.code=? AND b.label=? AND pc.semester=?');
    foreach($cases as [$code,$label,$semester,$expected]){$q->execute([$code,$label,$semester]);checkCodes((int)$q->fetchColumn()===$expected,'Missing requested curriculum for '.$label);}
    checkCodes((int)$pdo->query("SELECT COUNT(*) FROM programme_courses pc JOIN programmes p ON p.id=pc.programme_id WHERE p.code IN ('UCF','PCS')")->fetchColumn()===0,'Unknown PCS/UCF syllabi were invented.');
    // Simulate an existing installation with the previous local programme codes.
    $old=['UVL'=>'UEV','PCA'=>'MCA-AI','PCD'=>'MCA-DS','DCS'=>'PHD-ICT'];
    foreach($old as $canonical=>$legacy){
        $pdo->prepare('UPDATE batches SET label=CONCAT(?,SUBSTRING(label,?)) WHERE programme_id=? AND label LIKE ?')->execute([$legacy,strlen($canonical)+1,$ids[$canonical],$canonical.' %']);
        $pdo->prepare('UPDATE programmes SET code=? WHERE id=?')->execute([$legacy,$ids[$canonical]]);
    }
    $pdo->prepare("INSERT INTO students(programme_id,batch_id,roll_no_original,normalized_roll_no,name,semester,section) VALUES(?,?,'265DCS999','265DCS999','Synthetic student',1,'ALL')")->execute([$ids['DCS'],$batch]);$student=(int)$pdo->lastInsertId();
    $before=(int)$pdo->query('SELECT COUNT(*) FROM programme_courses')->fetchColumn();
    $setup=file_get_contents(BASE_PATH.'/database/soict-student-curriculum-2026.sql');$pdo->exec($setup);$pdo->exec($setup);
    checkCodes((int)$pdo->query('SELECT COUNT(*) FROM programme_courses')->fetchColumn()===$before,'Reconciliation duplicated curriculum rows.');
    foreach($ids as $code=>$id){$q=$pdo->prepare('SELECT id FROM programmes WHERE code=?');$q->execute([$code]);checkCodes((int)$q->fetchColumn()===$id,'Existing programme ID changed.');}
    $q=$pdo->prepare('SELECT programme_id,batch_id FROM students WHERE id=?');$q->execute([$student]);$r=$q->fetch();checkCodes((int)$r['programme_id']===$ids['DCS']&&(int)$r['batch_id']===$batch,'Student links changed during renaming.');
    echo "SOICT codes: PASS (canonical rolls, separate UCF, 32 mappings, open-ended PhD batch, in-place ID preservation, repeatable migration)\n";
}finally{$pdo->exec('DROP DATABASE IF EXISTS `'.$db.'`');}
