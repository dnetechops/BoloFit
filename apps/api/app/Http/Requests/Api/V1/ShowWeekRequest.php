<?php

namespace App\Http\Requests\Api\V1;

/** GET /weeks/{date}: any day in the wanted Monday-Sunday week (YYYY-MM-DD or "today"). */
class ShowWeekRequest extends ShowDayRequest {}
