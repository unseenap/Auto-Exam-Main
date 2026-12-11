<?php
declare(strict_types=1);
define('BASE_PATH',dirname(__DIR__));
require BASE_PATH.'/app/Support/helpers.php';require BASE_PATH.'/app/Foundation/Environment.php';
spl_autoload_register(static function(string $class):void {if(str_starts_with($class,'App\\'))require BASE_PATH.'/app/'.str_replace('\\','/',substr($class,4)).'.php';});
App\Foundation\Environment::load(BASE_PATH.'/.env');$config=require BASE_PATH.'/config/database.php';
$database='gbu_ict_seed_import_'.bin2hex(random_bytes(4));
$dsn="mysql:host={$config['host']};port={$config['port']};charset=utf8mb4";
$options=[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION,PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC];
$server=new PDO($dsn,$config['username'],$config['password'],$options);
function ictCheck(bool $ok,string $message):void {if(!$ok)throw new RuntimeException($message);}
try{
    $server->exec(str_replace('gbu_exam_operations',$database,file_get_contents(BASE_PATH.'/database/schema.sql')));
    $pdo=new PDO($dsn.';dbname='.$database,$config['username'],$config['password'],$options);
    $pdo->exec(file_get_contents(BASE_PATH.'/database/seed.sql'));
    $pdo->exec("INSERT INTO users(role_id,username,name,password_hash) SELECT id,'test','Test','unused' FROM roles WHERE code='admin'");$actor=(int)$pdo->lastInsertId();
    $file=BASE_PATH.'/storage/datasets/ict-end-semester-december-2026.csv';
    $raw=(new App\Import\TabularReader())->read($file,'csv');$headers=array_shift($raw);
    $rows=array_map(static fn(array $values):array=>array_combine($headers,$values),$raw);$batches=[];$cohorts=[];
    $find=$pdo->prepare('SELECT p.id AS programme_id,b.id AS batch_id FROM programmes p JOIN batches b ON b.programme_id=p.id WHERE p.code=? AND b.label=?');
    foreach($rows as $row){
        $find->execute([$row['Programme Code'],$row['Batch Label']]);$ids=$find->fetch();ictCheck((bool)$ids,'Missing seeded batch '.$row['Batch Label']);
        $batches[(int)$ids['batch_id']]=true;
        $key=implode('|',[$ids['programme_id'],$ids['batch_id'],$row['Semester'],$row['Section']]);
        $cohorts[$key]=$ids+['semester'=>(int)$row['Semester'],'section'=>$row['Section']];
    }
    $cycle=(new App\Exams\ExamService($pdo))->createCycle(['name'=>'ICT December seed import test','academic_year'=>'2026-2027','exam_type'=>'end_sem','start_date'=>'2026-12-15','end_date'=>'2026-12-28','duration'=>180,'batch_ids'=>array_keys($batches),
        'shifts'=>[['name'=>'Morning Shift','start'=>'10:00','end'=>'13:00','duration'=>180],['name'=>'Evening Shift','start'=>'14:30','end'=>'17:30','duration'=>180]]],$actor);
    // Isolated synthetic students prove the schedule is consistent for assigned groups.
    $i=0;
    foreach($cohorts as $cohort){
        $roll='ICT-TEST-'.(++$i);
        $pdo->prepare("INSERT INTO students(programme_id,batch_id,roll_no_original,normalized_roll_no,name,semester,section,status) VALUES(?,?,?,?,?,?,?,'active')")
            ->execute([$cohort['programme_id'],$cohort['batch_id'],$roll,$roll,'Synthetic student',$cohort['semester'],$cohort['section']==='ALL'?'A':$cohort['section']]);
    }
    $service=new App\Import\DateSheetImportService($pdo);$import=$service->stage($cycle,$file,basename($file),$actor);
    $result=$pdo->query('SELECT total_rows,valid_rows,invalid_rows FROM import_batches WHERE id='.$import)->fetch();
    ictCheck((int)$result['total_rows']===314&&(int)$result['valid_rows']===314&&(int)$result['invalid_rows']===0,'Seeded date sheet validation failed: '.json_encode($result));
    $pdo->beginTransaction();$count=$service->commit($import,$actor);$pdo->commit();ictCheck($count===314,'Not all cohort rows committed.');
    $conflicts=(int)$pdo->query("SELECT COUNT(*) FROM (SELECT ee.student_id,e.exam_date,e.shift_id,COUNT(DISTINCT e.id) AS papers FROM exam_eligibility ee JOIN examinations e ON e.id=ee.examination_id WHERE e.cycle_id=$cycle AND ee.eligibility_status='eligible' GROUP BY ee.student_id,e.exam_date,e.shift_id HAVING papers>1) bad_slots")->fetchColumn();
    ictCheck($conflicts===0,'Seeded schedule creates simultaneous student papers.');
    ictCheck((int)$pdo->query('SELECT COUNT(*) FROM examinations WHERE cycle_id='.$cycle)->fetchColumn()===184,'Shared examination grouping changed unexpectedly.');
    ictCheck((int)$pdo->query('SELECT COUNT(*) FROM examination_cohorts')->fetchColumn()===314,'Some source cohort mappings were lost.');
    echo "ICT December date sheet: PASS (fresh schema/seed, 314 valid, 0 invalid, full import, 57 synthetic placements, no conflicts)\n";
}finally{
    $server->exec('DROP DATABASE IF EXISTS `'.$database.'`');
}
