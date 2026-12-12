<?php
declare(strict_types=1);
namespace App\Foundation;

use RuntimeException;

final class DatabaseSchema
{
    /** The CLI installer already creates and selects its configured database. */
    public static function forSelectedDatabase(string $sql): string
    {
        $pattern='/\A\s*CREATE DATABASE IF NOT EXISTS gbu_exam_operations\s+CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;\s*USE gbu_exam_operations;\s*/i';
        $result=preg_replace($pattern,'',$sql,1,$count);
        if($result===null||$count!==1)throw new RuntimeException('The canonical schema database-selection header could not be removed safely.');
        return $result;
    }
}
