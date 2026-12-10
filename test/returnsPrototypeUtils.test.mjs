import assert from 'node:assert/strict';
import test from 'node:test';
import {
    canContinueToSubmission,
    canSubmitRequest,
    clearInvalidQuantityLine,
    getPreviousStep,
    isEligibleByShipAge,
    isValidRequestedQuantity,
    setSourceLineQuantity,
    setSourceLineSelection
} from '../force-app/main/default/lwc/returnsPrototype/returnsPrototypeUtils.js';

test('ship-age eligibility includes day 30 and excludes day 31', () => {
    assert.equal(isEligibleByShipAge(12, 30), true);
    assert.equal(isEligibleByShipAge(30, 30), true);
    assert.equal(isEligibleByShipAge(31, 30), false);
    assert.equal(isEligibleByShipAge(40, 30), false);
});

test('ship-age eligibility rejects invalid ages', () => {
    assert.equal(isEligibleByShipAge(-1, 30), false);
    assert.equal(isEligibleByShipAge(Number.NaN, 30), false);
});

test('requested quantity must be a whole number within the exact source-line quantity', () => {
    assert.equal(isValidRequestedQuantity(1, 4), true);
    assert.equal(isValidRequestedQuantity(4, 4), true);
    assert.equal(isValidRequestedQuantity(5, 4), false);
    assert.equal(isValidRequestedQuantity(0, 4), false);
    assert.equal(isValidRequestedQuantity(1.5, 4), false);
    assert.equal(isValidRequestedQuantity(1, 0), false);
});

test('selecting one duplicate product line leaves the other line unchanged', () => {
    const lines = [
        { id: 'fst-first', productName: 'Fittings', eligible: true, selected: false, shippedQuantity: 50 },
        { id: 'fst-second', productName: 'Fittings', eligible: true, selected: false, shippedQuantity: 10 }
    ];
    const next = setSourceLineSelection(lines, 'fst-first', true);
    assert.equal(next[0].selected, true);
    assert.equal(next[1].selected, false);
    assert.equal(next[0].shippedQuantity, 50);
    assert.equal(next[1].shippedQuantity, 10);
});

test('quantity changes stay attached to their exact duplicate source line', () => {
    const lines = [
        { id: 'fst-first', productName: 'Fittings', requestedQuantity: 1 },
        { id: 'fst-second', productName: 'Fittings', requestedQuantity: 1 }
    ];
    const next = setSourceLineQuantity(lines, 'fst-second', 8);
    assert.equal(next[0].requestedQuantity, 1);
    assert.equal(next[1].requestedQuantity, 8);
});

test('deselecting and reselecting an invalid line clears its error and keeps the last valid quantity', () => {
    let lines = [{ id: 'fst-first', eligible: true, selected: true, requestedQuantity: 1 }];
    let invalidLineIds = ['fst-first'];
    lines = setSourceLineSelection(lines, 'fst-first', false);
    invalidLineIds = clearInvalidQuantityLine(invalidLineIds, 'fst-first');
    lines = setSourceLineSelection(lines, 'fst-first', true);
    assert.equal(lines[0].selected, true);
    assert.equal(lines[0].requestedQuantity, 1);
    assert.deepEqual(invalidLineIds, []);
});

test('progression is blocked for an empty selection or invalid quantity', () => {
    assert.equal(canContinueToSubmission(0, false), false);
    assert.equal(canContinueToSubmission(1, true), false);
    assert.equal(canContinueToSubmission(2, false), true);
});

test('submission remains blocked after the first local submit to prevent duplicates', () => {
    assert.equal(canSubmitRequest(false, 1, false), true);
    assert.equal(canSubmitRequest(false, 1, true), false);
    assert.equal(canSubmitRequest(true, 1, false), false);
});

test('back navigation returns from submission to eligibility', () => {
    assert.equal(getPreviousStep('submission'), 'eligibility');
    assert.equal(getPreviousStep('eligibility'), 'eligibility');
});
