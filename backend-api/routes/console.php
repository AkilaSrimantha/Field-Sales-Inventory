<?php

use Illuminate\Support\Facades\Schedule;

Schedule::command('forecast:run')->monthlyOn(1, '01:00');
