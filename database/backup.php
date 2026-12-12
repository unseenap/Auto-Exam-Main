<?php
declare(strict_types=1);

if(PHP_SAPI!=='cli'){http_response_code(404);exit;}
$base=dirname(__DIR__);
require $base.'/app/Support/helpers.php';require $base.'/app/Foundation/Environment.php';
App\Foundation\Environment::load($base.'/.env');
$config=require $base.'/config/database.php';$appConfig=require $base.'/config/app.php';date_default_timezone_set($appConfig['timezone']);
try{
    $directory=realpath($argv[1]??$base.'/storage/backups');
    $workspace=str_replace('\\','/',realpath($base));$target=$directory===false?'':str_replace('\\','/',$directory);
    if(!$directory||($target!==$workspace&&strncasecmp($target,$workspace.'/',strlen($workspace)+1)!==0))throw new RuntimeException('Choose an existing backup directory inside the project workspace.');
    $database=preg_replace('/[^A-Za-z0-9_-]/','_',$config['database']);
    $file=$directory.DIRECTORY_SEPARATOR.$database.'_full_'.date('Ymd_His').'_'.bin2hex(random_bytes(2)).'.sql';
    $errorFile=$file.'.stderr';
    $executable=PHP_OS_FAMILY==='Windows'?dirname($base,2).'/mysql/bin/mysqldump.exe':'mysqldump';
    $command=[$executable,'--single-transaction','--routines','--triggers','--events','--hex-blob','--default-character-set=utf8mb4','--host='.$config['host'],'--port='.$config['port'],'--user='.$config['username'],'--result-file='.$file,$config['database']];
    $environment=getenv();$environment['MYSQL_PWD']=$config['password'];
    $process=proc_open($command,[0=>['pipe','r'],1=>['pipe','w'],2=>['file',$errorFile,'w']],$pipes,$base,$environment,['bypass_shell'=>true,'create_no_window'=>true]);
    if(!is_resource($process))throw new RuntimeException('Could not start the database backup.');
    fclose($pipes[0]);stream_get_contents($pipes[1]);fclose($pipes[1]);$exit=proc_close($process);
    if($exit!==0||!is_file($file)||filesize($file)<1000)throw new RuntimeException('Backup failed; diagnostic output is in '.$errorFile);
    $handle=fopen($file,'rb');fseek($handle,-min(4096,filesize($file)),SEEK_END);$tail=stream_get_contents($handle);fclose($handle);
    if(!str_contains($tail,'Dump completed'))throw new RuntimeException('Backup completion marker is missing; inspect '.$file);
    if(is_file($errorFile)&&filesize($errorFile)===0)unlink($errorFile);
    fwrite(STDOUT,$file.PHP_EOL);
}catch(Throwable $error){fwrite(STDERR,$error->getMessage().PHP_EOL);exit(1);}
