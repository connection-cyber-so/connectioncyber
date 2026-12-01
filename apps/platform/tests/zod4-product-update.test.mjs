import test from 'node:test';
import assert from 'node:assert/strict';

// Etapa B do audit (zod 3 -> 4): no zod 4, .partial() aplica o .default() de campos
// ausentes. Editar só nome/descrição pelo ProductCard não pode mudar o status.
const { productSchema, productUpdateSchema } = await import('../src/features/products/validations.ts');

test('criar produto sem status continua usando draft', () => {
  assert.deepEqual(productSchema.parse({ name: 'Produto teste' }), { name: 'Produto teste', status: 'draft' });
});

test('editar só nome e descrição não inclui status', () => {
  const parsed = productUpdateSchema.parse({ name: 'Novo nome', description: 'Nova descrição' });
  assert.deepEqual(parsed, { name: 'Novo nome', description: 'Nova descrição' });
  assert.equal('status' in parsed, false);
});

test('editar status explícito continua aceito e validado', () => {
  assert.deepEqual(productUpdateSchema.parse({ status: 'active' }), { status: 'active' });
  assert.equal(productUpdateSchema.safeParse({ status: 'deleted' }).success, false);
});

test('mensagem de erro em português segue em issues[0].message', () => {
  const parsed = productUpdateSchema.safeParse({ name: 'ab' });
  assert.equal(parsed.success, false);
  assert.equal(parsed.error.issues[0]?.message, 'O nome deve possuir no mínimo 3 caracteres.');
});
