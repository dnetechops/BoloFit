<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Web\Admin\AddFoodAliasRequest;
use App\Http\Requests\Web\Admin\SaveFoodRequest;
use App\Models\Food;
use App\Services\Admin\FoodCatalog;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

/** The foods FoodMatcher reads. Changes apply to new logs and edits; saved meals keep their kcal. */
class FoodController extends Controller
{
    public function index(Request $request, FoodCatalog $foods): View
    {
        $q = trim((string) $request->query('q')) ?: null;

        return view('admin.foods', ['foods' => $foods->search($q), 'q' => $q, 'prefill' => $request->query('add')]);
    }

    public function store(SaveFoodRequest $request, FoodCatalog $foods): RedirectResponse
    {
        $food = $foods->create($request->validated());

        return redirect()->route('admin.foods', ['q' => $food->name])->with('status', "Added {$food->name}.");
    }

    public function edit(Food $food): View
    {
        return view('admin.food-edit', ['food' => $food]);
    }

    public function update(SaveFoodRequest $request, Food $food, FoodCatalog $foods): RedirectResponse
    {
        $foods->update($food, $request->validated());

        return redirect()->route('admin.foods', ['q' => $food->name])->with('status', "Saved {$food->name}.");
    }

    public function addAlias(AddFoodAliasRequest $request, Food $food, FoodCatalog $foods): RedirectResponse
    {
        $alias = $request->validated('alias');
        $foods->addAlias($food, $alias);

        return redirect()->route('admin.dashboard')->with('status', "\"{$alias}\" now matches {$food->name}.");
    }
}
